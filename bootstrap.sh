#!/bin/bash
# ============================================================================
# macOS bootstrap: fresh Mac -> working machine
# ============================================================================
#   1. Xcode Command Line Tools
#   2. Homebrew
#   3. brew bundle (Brewfile: formulae, casks, App Store apps, VS Code extensions),
#      then a daily background `brew upgrade` (homebrew/autoupdate)
#   4. Symlink dotfiles (GNU stow)
#   5. macOS defaults
#   6. Toolchains and shell (fish login shell, fisher, TPM, Node, .NET tools)
#   7. Claude Code sessions, if ~/claude-migration.tgz is present
#
# On a brand-new Mac (no git yet):
#   xcode-select --install          # wait for it to finish
#   git clone https://github.com/danglefoot/dotfiles.git ~/.dotfiles
#   ~/.dotfiles/bootstrap.sh
#
# Safe to re-run: every step checks before acting. A failed step warns and the
# script carries on, then lists what failed at the end.
# Run one step only:  ./bootstrap.sh defaults   (clt|brew|bundle|link|defaults|tools|claude)
#
# setup.sh remains the cross-platform (Linux/Windows) symlink script; this one
# is macOS-only and does not call it.
# ============================================================================
set -uo pipefail

DOTFILES_DIR="${DOTFILES_DIR:-$HOME/.dotfiles}"
DOTFILES_REPO="https://github.com/danglefoot/dotfiles.git"
CLAUDE_ARCHIVE="${CLAUDE_ARCHIVE:-$HOME/claude-migration.tgz}"

# Third-party taps the Brewfile installs from. Homebrew refuses to load
# formulae from a tap until it has been trusted.
TRUSTED_TAPS=(fluxcd/tap)

# Seconds between unattended `brew upgrade` runs (homebrew/autoupdate).
# Set to 0 to leave upgrades manual.
BREW_AUTOUPDATE_INTERVAL=86400

NODE_VERSIONS=(22 24)
NODE_DEFAULT=22
NPM_GLOBALS=(@angular/cli @angular/language-server @google/gemini-cli pnpm vscode-langservers-extracted)
PNPM_GLOBALS=(nx)
DOTNET_TOOLS=(dotnet-ef easydotnet)
DOTNET_TOOLS_PRERELEASE=(roslyn-language-server)

FAILED=()
step() { printf '\n\033[1m==> %s\033[0m\n' "$1"; }
ok()   { echo "  ✓ $1"; }
warn() { echo "  ⚠️  $1"; }
fail() { echo "  ✗ $1"; FAILED+=("$1"); }

[[ "$OSTYPE" == darwin* ]] || { echo "bootstrap.sh is macOS-only; use setup.sh elsewhere."; exit 1; }

# ----------------------------------------------------------------------------
# 1. Xcode Command Line Tools
# ----------------------------------------------------------------------------
install_clt() {
    step "Xcode Command Line Tools"
    if xcode-select -p > /dev/null 2>&1; then
        ok "already installed"
        return
    fi
    xcode-select --install > /dev/null 2>&1 || true
    echo "  Finish the installer dialog; waiting..."
    until xcode-select -p > /dev/null 2>&1; do sleep 10; done
    ok "installed"
}

# ----------------------------------------------------------------------------
# 2. Homebrew
# ----------------------------------------------------------------------------
load_brew() {
    local b
    for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
        if [ -x "$b" ]; then eval "$("$b" shellenv)"; return 0; fi
    done
    return 1
}

install_brew() {
    step "Homebrew"
    if load_brew; then
        ok "already installed"
    else
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        load_brew || { fail "Homebrew install"; return 1; }
        ok "installed"
    fi

    if [ ! -d "$DOTFILES_DIR/.git" ]; then
        git clone "$DOTFILES_REPO" "$DOTFILES_DIR" || { fail "clone dotfiles"; return 1; }
        ok "cloned dotfiles to $DOTFILES_DIR"
    fi
}

# ----------------------------------------------------------------------------
# 3. brew bundle
# ----------------------------------------------------------------------------
run_bundle() {
    step "brew bundle"
    load_brew || { fail "brew bundle (Homebrew missing)"; return 1; }

    local tap
    for tap in "${TRUSTED_TAPS[@]}"; do
        brew tap "$tap" && brew trust "$tap" || warn "could not tap/trust $tap"
    done

    if grep -q '^mas ' "$DOTFILES_DIR/Brewfile" && [ -t 0 ]; then
        echo "  App Store apps need you signed in: open App Store, sign in, then press Enter."
        open -a "App Store"
        read -r
    fi

    # Not fatal: one unavailable cask or App Store app should not stop the rest.
    local log rc
    log="$(mktemp -t brew-bundle)"
    brew bundle --file="$DOTFILES_DIR/Brewfile" 2>&1 | tee "$log"
    rc=${PIPESTATUS[0]}

    # The Brewfile installs Xcode from the App Store part-way through. Until
    # its licence is accepted, brew and git refuse to run, so everything after
    # it fails. Accept it and go round once more; the second pass also retries
    # downloads that timed out.
    if [ "$rc" -ne 0 ]; then
        accept_xcode_license
        echo "  Some entries failed; running brew bundle once more..."
        brew bundle --file="$DOTFILES_DIR/Brewfile" 2>&1 | tee "$log"
        rc=${PIPESTATUS[0]}
    else
        accept_xcode_license
    fi

    if [ "$rc" -eq 0 ]; then
        ok "Brewfile installed"
    else
        # An app that was already installed by hand cannot always be adopted
        # by its cask (macOS blocks the ownership change). The app is there
        # and works, so that is a warning, not a failure.
        local name real=()
        while IFS= read -r name; do
            [ -n "$name" ] || continue
            if grep -qE "^Error: $name: (Failure while executing; .*/Applications/|It seems the existing|It seems there is already)" "$log"; then
                warn "$name: already installed, not managed by Homebrew"
            else
                real+=("$name")
            fi
        done < <(sed -n 's/^Installing \(.*\) has failed!$/\1/p' "$log" | sort -u)
        if [ ${#real[@]} -gt 0 ]; then
            fail "brew bundle: ${real[*]} (re-run: $0 bundle)"
        else
            ok "Brewfile installed (apart from the warnings above)"
        fi
    fi
    rm -f "$log"

    schedule_brew_upgrades
}

# Accept the Xcode licence if the full Xcode is installed and it has not been
# agreed to yet.
accept_xcode_license() {
    local xb=/Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild
    [ -x "$xb" ] || return 0
    "$xb" -license check < /dev/null > /dev/null 2>&1 && return 0
    echo "  Accepting the Xcode licence (needs sudo)..."
    sudo "$xb" -license accept && ok "Xcode licence accepted" || fail "Xcode licence (run: sudo xcodebuild -license accept)"
}

# Run `brew upgrade` in the background on a timer, so nothing depends on
# remembering to do it.
schedule_brew_upgrades() {
    [ "$BREW_AUTOUPDATE_INTERVAL" -gt 0 ] || return 0
    brew tap homebrew/autoupdate > /dev/null 2>&1 || { warn "brew autoupdate: could not tap homebrew/autoupdate"; return 0; }
    brew trust homebrew/autoupdate > /dev/null 2>&1 || true
    if brew autoupdate status 2> /dev/null | grep -qi 'running'; then
        ok "brew autoupdate already scheduled"
    elif brew autoupdate start "$BREW_AUTOUPDATE_INTERVAL" --upgrade --cleanup > /dev/null; then
        ok "brew upgrade scheduled every $((BREW_AUTOUPDATE_INTERVAL / 3600))h"
    else
        warn "brew autoupdate: run 'brew autoupdate start $BREW_AUTOUPDATE_INTERVAL --upgrade --cleanup'"
    fi
}

# ----------------------------------------------------------------------------
# 4. Symlink dotfiles
# ----------------------------------------------------------------------------
link_dotfiles() {
    step "Dotfiles"
    command -v stow > /dev/null || { fail "stow not installed (brew bundle step)"; return 1; }
    accept_xcode_license   # git refuses to run without it once Xcode is installed

    # nvim config is a submodule with an SSH URL; fetch over HTTPS so this
    # works before any SSH key exists (the repo is public).
    if git -C "$DOTFILES_DIR" -c url."https://github.com/".insteadOf="git@github.com:" \
        submodule update --init --recursive; then
        ok "submodules"
    else
        fail "git submodules"
    fi

    # Create these as real directories first so stow links their contents
    # rather than the directory itself: each also holds machine-local files
    # that must stay out of the repo (fish_variables, tmux plugins, SSH keys,
    # Claude sessions, tool-installed binaries).
    mkdir -p "$HOME/.config"/{bat,fish,gh-dash,git,lazygit,tmux} \
        "$HOME/.claude" "$HOME/.local/bin" "$HOME/.ssh"
    chmod 700 "$HOME/.ssh"

    local pkg
    for pkg in bat bin claude fish gh-dash ghostty git ideavimrc k9s karabiner lazygit \
        nushell nvim sesh ssh starship tmux vsvimrc; do
        [ -d "$DOTFILES_DIR/$pkg" ] || continue
        local args=(--dir="$DOTFILES_DIR" --target="$HOME" --ignore='\.DS_Store')
        # --no-folding: link files, never whole directories, where the target
        # directory also collects runtime files (history, logs, tool binaries).
        # The claude package's helper scripts are excluded by its
        # .stow-local-ignore.
        case "$pkg" in
            bin | gh-dash | k9s | nushell | ssh) args+=(--no-folding) ;;
        esac
        local err
        if err="$(stow "${args[@]}" -R "$pkg" 2>&1 > /dev/null)"; then
            ok "$pkg"
        else
            # Name the files in the way: usually a real file copied from a
            # backup where the repo's link should go.
            local blockers
            blockers="$(printf '%s\n' "$err" | sed -n 's/.* over existing target \(.*\) since .*/~\/\1/p' | paste -sd' ' -)"
            fail "stow $pkg: ${blockers:-$err} (the repo has its own copy: remove or move these, then re-run: $0 link)"
        fi
    done

    # LaunchAgents are copied, not symlinked: launchd is unreliable with
    # symlinked plists. The ntfy agent needs ~/.config/ntfy/client.yml (holds a
    # token, so it is restored by hand; see MANUAL_APPS.md).
    local agent=net.buttcode.ntfy-subscribe
    if [ -f "$DOTFILES_DIR/launchd/$agent.plist" ]; then
        mkdir -p "$HOME/Library/LaunchAgents" "$HOME/Library/Logs/ntfy"
        cp "$DOTFILES_DIR/launchd/$agent.plist" "$HOME/Library/LaunchAgents/"
        if [ -f "$HOME/.config/ntfy/client.yml" ]; then
            launchctl bootout "gui/$(id -u)/$agent" 2> /dev/null || true
            launchctl bootstrap "gui/$(id -u)" "$HOME/Library/LaunchAgents/$agent.plist" \
                && ok "launchd: $agent loaded" || fail "launchd: $agent"
        else
            warn "launchd: $agent installed but not loaded (no ~/.config/ntfy/client.yml yet)"
        fi
    fi

    # VS Code keeps its settings outside ~/.config, so stow cannot reach them.
    local code_dir="$HOME/Library/Application Support/Code/User" f
    mkdir -p "$code_dir"
    for f in keybindings.json settings.json; do
        [ -f "$DOTFILES_DIR/vscode/$f" ] || continue
        if [ -e "$code_dir/$f" ] && [ ! -L "$code_dir/$f" ]; then
            mv "$code_dir/$f" "$code_dir/$f.backup"
        fi
        ln -sfn "$DOTFILES_DIR/vscode/$f" "$code_dir/$f" && ok "vscode/$f"
    done
}

# ----------------------------------------------------------------------------
# 5. macOS defaults (values read from the previous Mac, 2026-12-26)
# ----------------------------------------------------------------------------
macos_defaults() {
    step "macOS defaults"

    # Appearance
    defaults write NSGlobalDomain AppleInterfaceStyle -string Dark
    defaults write NSGlobalDomain AppleShowAllExtensions -bool true
    defaults write NSGlobalDomain AppleMiniaturizeOnDoubleClick -bool false

    # Keyboard: fast repeat, no accent popup on hold, F-keys act as F-keys,
    # Tab moves focus through all controls
    defaults write NSGlobalDomain KeyRepeat -int 5
    defaults write NSGlobalDomain InitialKeyRepeat -int 25
    defaults write NSGlobalDomain ApplePressAndHoldEnabled -bool false
    defaults write NSGlobalDomain com.apple.keyboard.fnState -bool true
    defaults write NSGlobalDomain AppleKeyboardUIMode -int 3
    defaults write com.apple.HIToolbox AppleFnUsageType -int 3

    # Pointer: tap to click, faster mouse tracking
    defaults write com.apple.AppleMultitouchTrackpad Clicking -bool true
    defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true
    defaults -currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 1
    defaults write NSGlobalDomain com.apple.mouse.scaling -float 3

    # Dock: auto-hide with no delay, small icons, group windows by app in
    # Mission Control. Hot corners: top-left = application windows,
    # bottom-left = Mission Control.
    defaults write com.apple.dock autohide -bool true
    defaults write com.apple.dock autohide-delay -float 0
    defaults write com.apple.dock tilesize -int 45
    defaults write com.apple.dock expose-group-apps -bool true
    defaults write com.apple.dock wvous-tl-corner -int 3
    defaults write com.apple.dock wvous-tl-modifier -int 0
    defaults write com.apple.dock wvous-bl-corner -int 2
    defaults write com.apple.dock wvous-bl-modifier -int 0

    # Finder: column view, path and status bars, new windows open Recents
    defaults write com.apple.finder FXPreferredViewStyle -string clmv
    defaults write com.apple.finder ShowPathbar -bool true
    defaults write com.apple.finder ShowStatusBar -bool true
    defaults write com.apple.finder NewWindowTarget -string PfAF

    # Window tiling off (Rectangle Pro does this)
    defaults write com.apple.WindowManager EnableTilingByEdgeDrag -bool false
    defaults write com.apple.WindowManager EnableTopTilingByEdgeDrag -bool false
    defaults write com.apple.WindowManager EnableTilingOptionAccelerator -bool false
    defaults write com.apple.WindowManager EnableTiledWindowMargins -bool false

    # Menu bar: battery percentage
    defaults -currentHost write com.apple.controlcenter BatteryShowPercentage -bool true

    killall Dock Finder SystemUIServer > /dev/null 2>&1 || true
    ok "written (keyboard and trackpad settings apply after logging out)"
    echo "  Not scripted: Dock app order, keyboard shortcuts, language/region (en_GB),"
    echo "  and per-app privacy permissions (Karabiner, Rectangle Pro, terminals)."
}

# ----------------------------------------------------------------------------
# 6. Toolchains and shell
# ----------------------------------------------------------------------------
setup_tools() {
    step "Shell and toolchains"
    load_brew || true

    # fish as login shell
    local fish_bin
    fish_bin="$(command -v fish || true)"
    if [ -n "$fish_bin" ]; then
        grep -qx "$fish_bin" /etc/shells || echo "$fish_bin" | sudo tee -a /etc/shells > /dev/null
        if [ "$(dscl . -read "$HOME" UserShell | awk '{print $2}')" != "$fish_bin" ]; then
            chsh -s "$fish_bin" && ok "login shell set to fish" || fail "chsh to fish"
        else
            ok "fish is the login shell"
        fi
        # fisher + plugins listed in fish_plugins. The plugin files are tracked
        # in the fish package, so once stow has linked them there is nothing to
        # install (and fisher refuses to install over existing files).
        if [ -L "$HOME/.config/fish/functions/fisher.fish" ]; then
            ok "fisher plugins (linked from dotfiles)"
        elif fish -c 'functions -q fisher; or begin; curl -sL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source; end; fisher update' > /dev/null; then
            ok "fisher plugins"
        else
            fail "fisher plugins"
        fi
    fi

    # tmux plugin manager
    local tpm="$HOME/.config/tmux/plugins/tpm"
    if command -v tmux > /dev/null; then
        [ -d "$tpm" ] || git clone --depth 1 https://github.com/tmux-plugins/tpm "$tpm"
        "$tpm/bin/install_plugins" > /dev/null && ok "tmux plugins" || warn "tmux plugins: press prefix+I inside tmux"
    fi

    # Node via fnm, then global packages on the default version
    if command -v fnm > /dev/null; then
        local v
        for v in "${NODE_VERSIONS[@]}"; do fnm install "$v" > /dev/null 2>&1 || fail "fnm install $v"; done
        fnm default "$NODE_DEFAULT"
        eval "$(fnm env --shell bash)"
        fnm use "$NODE_DEFAULT" > /dev/null
        npm install -g "${NPM_GLOBALS[@]}" > /dev/null && ok "node $(node -v) + npm globals" || fail "npm globals"
        if command -v pnpm > /dev/null; then
            PNPM_HOME="$HOME/Library/pnpm" PATH="$HOME/Library/pnpm:$PATH" \
                pnpm add -g "${PNPM_GLOBALS[@]}" > /dev/null 2>&1 && ok "pnpm globals" || warn "pnpm globals: run 'pnpm setup' then 'pnpm add -g ${PNPM_GLOBALS[*]}'"
        fi
    fi

    # .NET global tools (needs an SDK: dotnet-sdk cask or the Microsoft installer)
    if command -v dotnet > /dev/null; then
        local t
        for t in "${DOTNET_TOOLS[@]}"; do
            dotnet tool update -g "$t" > /dev/null && ok "dotnet tool $t" || fail "dotnet tool $t"
        done
        for t in "${DOTNET_TOOLS_PRERELEASE[@]}"; do
            dotnet tool update -g "$t" --prerelease > /dev/null && ok "dotnet tool $t" || fail "dotnet tool $t"
        done
    else
        warn "dotnet not installed; skipped global tools (${DOTNET_TOOLS[*]} ${DOTNET_TOOLS_PRERELEASE[*]})"
    fi
}

# ----------------------------------------------------------------------------
# 7. Claude Code state
# ----------------------------------------------------------------------------
restore_claude() {
    step "Claude Code sessions"
    if [ -f "$CLAUDE_ARCHIVE" ]; then
        "$DOTFILES_DIR/migrate/import-claude.sh" "$CLAUDE_ARCHIVE" || fail "claude import"
    else
        warn "no archive at $CLAUDE_ARCHIVE; skipped (see migrate/export-claude.sh)"
    fi
}

# ----------------------------------------------------------------------------
case "${1:-all}" in
    clt) install_clt ;;
    brew) install_brew ;;
    bundle) run_bundle ;;
    link) link_dotfiles ;;
    defaults) macos_defaults ;;
    tools) setup_tools ;;
    claude) restore_claude ;;
    all)
        install_clt
        install_brew
        run_bundle
        link_dotfiles
        macos_defaults
        setup_tools
        restore_claude
        ;;
    *) echo "usage: $0 [clt|brew|bundle|link|defaults|tools|claude]"; exit 2 ;;
esac

echo
if [ ${#FAILED[@]} -gt 0 ]; then
    echo "Finished with ${#FAILED[@]} problem(s):"
    printf '  - %s\n' "${FAILED[@]}"
    exit 1
fi
echo "✅ Done. Remaining manual steps are in MANUAL_APPS.md."
