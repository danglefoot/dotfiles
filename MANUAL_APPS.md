# Manual apps and migration notes

Inventory of this Mac taken 2026-12-26, ahead of a fresh install on the replacement.
Anything in the Brewfile is installed by `bootstrap.sh`; this file covers the rest.

## 1. Already in the Brewfile

**Casks:** UnnaturalScrollWheels, Azure CLI, mitmproxy, BlackHole 2ch, gcloud CLI, fonts
(Symbols Nerd Font, Atkinson Hyperlegible Mono), Claude Code CLI, keymapp.

**Formulae added by hand:** starship (was a standalone install in `/usr/local/bin`).

**App Store (`mas`):** Bitwarden, Kindle, Telegram, Todoist, WhatsApp,
Windows App, WireGuard, Xcode.

Keynote, Numbers and Pages are kept but deliberately not in the Brewfile: they ship
with a new Mac, and the App Store IDs recorded here are the older 14.5 builds (plus
Pages 16 "Creator Studio"), which would install as duplicates.

`mas` can only install apps already "purchased" on the Apple ID, and needs you signed in
to the App Store first.

## 2. Adopted into the Brewfile from hand installs

Android Studio, Dash, Rider, Visual Studio Code, Docker, Ghostty, Claude, Google Chrome,
Firefox, Microsoft Edge, Microsoft Teams, Google Drive (brings the Docs/Sheets/Slides
shortcut apps), Alfred, Karabiner-Elements, Rectangle Pro, Tailscale, NordVPN, TG Pro,
Obsidian, MarkEdit, Wispr Flow, kdiff3, balenaEtcher, HandBrake, Transmission, Usenapp,
IINA, VLC, Plex, TIDAL, Sonos, Moonlight, Steam, .NET SDK 8 and 10.

New: Bruno (API client, replacing Insomnia and Postman).

Notes:

- **Alfred:** the cask installs Alfred 6; this Mac has Alfred 5. Check the Powerpack
  licence covers it.
- **Rider:** plain cask, not through JetBrains Toolbox. Use one or the other, since
  Toolbox would install a second copy.
- **.NET:** `dotnet-sdk@8` and `dotnet-sdk@10` are pinned to their major versions, to
  match what the projects in `~/code` target. The unversioned `dotnet-sdk` cask tracks
  the newest major (11 at the time of writing) and is deliberately not used.
- **Licences to re-enter:** Alfred, Dash, Rectangle Pro (export settings first), TG Pro,
  Usenapp.
- **Hammerspoon** was left out: `~/.hammerspoon/init.lua` is empty, so it looks unused.

## 3. No usable cask — install by hand

| App | Where from |
|---|---|
| Canon IJ Scan Utility | Canon support site |
| VMware Fusion | Broadcom portal (login required). VMs live in `~/Virtual Machines.localized`: copy that folder across |
| Cyberpunk 2077 (`~/Applications`) | Steam shortcut; reinstall via Steam |

Nothing to do: Safari, `Chrome Apps`/`Edge Apps` (web-app shims, recreated by the
browser), `Claude Code URL Handler` (recreated by Claude Code), `/Applications/__MACOSX`
(unzip debris).

**Licensed fonts** (no cask; copy from `~/Library/Fonts`): Berkeley Mono (+ Nerd Font
patched build), Dank Mono. Ghostty and VS Code config both expect Berkeley Mono.

## Dropped (not coming to the new Mac)

The Unarchiver, TickTick, Middle, Rex, RODE Central, Synology Assistant, DDPM,
Navigation Updater, Zoom, Adobe Acrobat, Cursor, Windsurf, Fleet, Insomnia, Postman,
iTerm, JetBrains Toolbox, Apple Configurator, Spotify, Prime Video, Sky Go, GarageBand,
iMovie, IPTV Expert, IPTVBoss, PiPifier, HTTPie, Linear, TextMate.

Removed from the Brewfile because the app was already gone from the old Mac:
Rectangle (replaced by Rectangle Pro), QLMarkdown, Tunnelblick, zNotch.

## 4. Secrets and state to carry across by hand

None of this is in git, and none of it should go in this (public) repo.

| What | Path | Why it matters |
|---|---|---|
| SSH keys | `~/.ssh/id_ed25519`, `~/.ssh/id_rsa` (+ `.pub`) | Or generate new ones and re-register |
| sops age key | `~/.config/sops/age/keys.txt` | **Irreplaceable**: decrypts sops secrets in the homelab repos |
| Talos | `~/code/talos-homelab/clusterconfig/` (`talosconfig`, node yaml), `~/code/talos-homelab/kubeconfig` | gitignored |
| Kube configs | `~/.kube/config*`, `~/k3s.yaml` | |
| ntfy client | `~/.config/ntfy/client.yml` | Holds an access token; feeds the ntfy LaunchAgent |
| Site env files | `~/code/sweetiepie/.env.development`, `.env.production` | gitignored |
| Loose files in `~` | `~/secrets/`, `~/pub-cert.pem` | Not inspected; check before wiping |
| Claude Code | `~/.claude`, `~/.claude.json` | See `migrate/export-claude.sh` |

Do **not** copy `~/.ssh/config` or `~/.local/bin/ntfy-notify.sh` back from a backup: the
dotfiles link their own copies, and a real file in the way makes `bootstrap.sh link` fail
for that package.

Re-authenticate rather than copy: `gh auth login`, `az login`, `gcloud auth login`,
Docker, Tailscale, `claude` (`/login`; the token lives in the Keychain and does not move).

## 5. System inventory

**User LaunchAgents** (`~/Library/LaunchAgents`)

- `net.buttcode.ntfy-subscribe` — yours. Runs `ntfy subscribe --from-config`, which calls
  `~/.local/bin/ntfy-notify.sh` (terminal-notifier). Both the plist (`launchd/`) and the script
  (`bin/`) are in dotfiles; needs `ntfy` and `terminal-notifier` (both in the Brewfile).
- `com.jetbrains.AppCode.BridgeService`, `com.microsoft.EdgeUpdater.*`,
  `com.valvesoftware.steamclean` — recreated by their apps.

**System agents/daemons** — all vendor-installed (Adobe, Google, Microsoft, Docker,
NordVPN, Zoom, TG Pro, Oracle Java, TeamViewer). TeamViewer and Oracle Java have no app
left on this Mac, so they are leftovers.

**crontab** — none. **/etc/hosts** — stock, plus Docker Desktop's
`kubernetes.docker.internal` entry (recreated by Docker). **brew services** — none running.

**Node (fnm)** — v22.12.0 (default), v24.18.0. Globals on v22: `@angular/cli`,
`@angular/language-server`, `@google/gemini-cli`, `pnpm`, `vscode-langservers-extracted`.
pnpm global: `nx`. `~/.nvm` (v20, v21, v22) is a leftover from before fnm.

**.NET global tools** — `dotnet-ef` 7.0.9, `easydotnet` 3.4.11,
`roslyn-language-server` 5.9.0-1.26303.1 (prerelease).

**Other** — bun (`~/.bun`), Claude Code (native install in `~/.local/bin` on the old Mac; `claude-code` cask from now on), fisher plugins
(`fzf.fish`), tmux plugins via TPM, Rider plugins (see `rider-plugins.md`).
