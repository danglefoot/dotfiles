if status is-interactive
    # Commands to run in interactive sessions can go here
end

starship init fish | source
zoxide init fish | source

# fzf: fd feeds it (respects .gitignore, faster than find) for bare `fzf` and
# for Alt-C (cd into a directory, with an eza tree preview).
set -gx FZF_DEFAULT_COMMAND "fd --hidden --strip-cwd-prefix --exclude .git"
set -gx FZF_ALT_C_COMMAND "fd --type=d --hidden --strip-cwd-prefix --exclude .git"
set -gx FZF_ALT_C_OPTS "--preview 'eza --tree --color=always {} | head -200'"
fzf --fish | source

# fzf.fish (fisher plugin) adds git-aware pickers with previews:
#   Ctrl-T      files/dirs below cwd (bat/eza preview; replaces fzf's Ctrl-T)
#   Ctrl-R      history (replaces fzf's Ctrl-R)
#   Ctrl-Alt-L  git log     -> inserts the chosen commit hash(es)
#   Ctrl-Alt-S  git status  -> inserts the chosen path(s)
#   Ctrl-Alt-P  processes, Ctrl-V shell variables
# Pinned to v10.3: v11+ needs fish 4's named-key bindings. Re-run its binding
# setup after `fzf --fish` so it wins for Ctrl-T/Ctrl-R; fzf's Alt-C is kept.
set -g fzf_fd_opts --hidden --exclude=.git
if functions -q fzf_configure_bindings
    fzf_configure_bindings --directory=\ct --history=\cr
end

# Syntax-highlighting colors. Use *named* ANSI colors (not hardcoded hex) so
# they resolve through Ghostty's active palette and stay readable on both the
# light and dark GitHub themes as macOS appearance switches. fish's built-in
# defaults are hardcoded hex (e.g. teal operator, olive quote) that wash out on
# the bright light-high-contrast background.
set -g fish_color_command blue --bold
set -g fish_color_param normal
set -g fish_color_keyword red --bold
set -g fish_color_quote green
set -g fish_color_redirection magenta
set -g fish_color_end magenta
set -g fish_color_operator cyan
set -g fish_color_escape cyan
set -g fish_color_comment brblack
set -g fish_color_autosuggestion brblack
set -g fish_color_error red
set -g fish_color_option blue

alias ll="eza -l -g --icons --git"
alias llt="eza -1 --icons --tree --git-ignore"
alias k="kubectl"
alias kns='kubectl config set-context --current --namespace'

# Git aliases
alias g="git"
alias gs="git status"
alias ga="git add"
alias gaa="git add --all"
alias gc="git commit"
alias gcm="git commit -m"
alias gca="git commit --amend"
alias gcan="git commit --amend --no-edit"
alias gp="git push"
alias gpf="git push --force-with-lease"
alias gl="git pull"
alias gf="git fetch"
alias gd="git diff"
alias gds="git diff --staged"
alias gco="git checkout"
alias gcob="git checkout -b"
alias gb="git branch"
alias gba="git branch -a"
alias gbd="git branch -d"
alias glog="git log --oneline --graph --decorate"
alias gloga="git log --oneline --graph --decorate --all"
alias gst="git stash"
alias gstp="git stash pop"
alias gstl="git stash list"
alias gr="git restore"
alias grs="git restore --staged"
alias gsw="git switch"
alias gswc="git switch -c"
alias gm="git merge"
alias grb="git rebase"
alias grbi="git rebase -i"
alias grbc="git rebase --continue"
alias grba="git rebase --abort"
alias gcp="git cherry-pick"
alias gcl="git clone"
alias gsh="git show"
alias gwt="git worktree"

function y
	set tmp (mktemp -t "yazi-cwd.XXXXXX")
	yazi $argv --cwd-file="$tmp"
	if set cwd (command cat -- "$tmp"); and [ -n "$cwd" ]; and [ "$cwd" != "$PWD" ]
		builtin cd -- "$cwd"
	end
	rm -f -- "$tmp"
end

function mkcd
    mkdir -p $argv[1]
    and cd $argv[1]
end

# pnpm
if test (uname) = Darwin
    set -gx PNPM_HOME "$HOME/Library/pnpm"
else
    set -gx PNPM_HOME "$HOME/.local/share/pnpm"
end
if not string match -q -- $PNPM_HOME $PATH
  set -gx PATH "$PNPM_HOME" $PATH
end
# pnpm 11+ puts global commands in $PNPM_HOME/bin
if not string match -q -- "$PNPM_HOME/bin" $PATH
  set -gx PATH "$PNPM_HOME/bin" $PATH
end
# pnpm end

set -gx XDG_CONFIG_HOME $HOME/.config
set -gx XDG_DATA_HOME $HOME/.local/share
set -gx XDG_STATE_HOME $HOME/.local/state
set -gx XDG_CACHE_HOME $HOME/.cache
set -gx EDITOR (type -p nvim)

# Basic ANSI colors only, so fd/ls output follows the terminal theme (readable
# in both light and dark). Without this, fd falls back to hardcoded 256-colors.
set -gx LS_COLORS 'di=1;34:ln=36:so=35:pi=33:ex=32:bd=1;33:cd=1;33:su=31:sg=31:tw=1;34:ow=1;34'

# bun
set --export BUN_INSTALL "$HOME/.bun"
set --export PATH $BUN_INSTALL/bin $PATH

if test (uname) = Darwin
    set -gx DOTNET_ROOT /usr/local/share/dotnet
else
    # dotnet-install.sh puts the SDK in ~/.dotnet on Linux
    set -gx DOTNET_ROOT $HOME/.dotnet
end
fish_add_path $HOME/.dotnet
fish_add_path $HOME/.dotnet/tools # global dotnet tools (e.g. dotnet-easydotnet for C# LSP)
fish_add_path $DOTNET_ROOT
# ~/.local/bin is handled early in conf.d/00-path.fish

set -gx TALOSCONFIG $HOME/src/talos-homelab/clusterconfig/talosconfig
