# Rider restore notes

Audit of this Mac taken 2026-12-27 (Rider 2026.2.3.1, IdeaVim 2.47.3), for a fresh
install on the replacement. Read-only audit: nothing in Rider was changed.

## Current state

- **Config dir in use:** `~/Library/Application Support/JetBrains/Rider2026.2` (2.1 GB,
  last written 2026-12-27). `Rider2026.1` (1.8 GB, last written 2026-08-05) is the
  previous version's leftover and can be ignored.
- **Remote-dev client:** `~/Library/Application Support/JetBrains/JetBrainsClient262.8665.400`,
  with IdeaVim, IdeaVim-EasyMotion, AceJump, Which-Key and Gruvbox installed client-side.
  One SSH target is configured in Rider: `devbox`.
- **Install method:** Rider on this Mac is managed by JetBrains Toolbox (so are Android
  Studio and Fleet). The Brewfile installs Rider and Android Studio as plain casks instead.
- **IdeaVim config:** `~/.ideavimrc` is a symlink into this repo
  (`ideavimrc/.ideavimrc`). Nothing at `~/.config/ideavim`.

## 1. What Backup and Sync carries

Backup and Sync is on, signed in with a JetBrains Account. Before switching, open
**Settings > Backup and Sync** on this Mac and confirm the last sync time is recent: the
local sync snapshot was last written on 2026-05-30, which I could not reconcile with the
server from outside the IDE.

Carried (present in the sync snapshot):

- Keymaps: `Visual Studio (macOS) copy` (the active one) and `Visual Studio copy`
- Colour schemes: customised `Rider Dark` and `Rider Light`
- Code style: `Default`
- UI, editor, debugger, diff, terminal, VCS, file types, notifications, spellchecker
  dictionary, database drivers and database settings
- ReSharper machine-wide settings
- The plugin list (sync reinstalls marketplace plugins by ID)

Deliberately excluded in your sync settings: the editor font, and the SpecFlow plugin.

## 2. Copy manually

| What | Source path | Note |
|---|---|---|
| ReSharper global settings layer | `~/Library/Application Support/JetBrains/Rider2026.2/resharper-host/GlobalSettingsStorage.DotSettings` | 3 KB, 23 entries. Not in the sync snapshot |
| IdeaVim local settings | `.../Rider2026.2/options/vim_settings.xml`, `vim_settings_local.xml` | Not in the sync snapshot |
| SSH / remote-dev targets | `.../Rider2026.2/options/sshConfigs.xml` | One entry (`devbox`); quicker to recreate |
| Live template | `.../Rider2026.2/templates/GDScript.xml` | Only custom template set |
| Shelved changes | `~/code/connectedid/.idea/.idea.connectedid.dir/.idea/shelf/` (4 shelves, Mar-May 2024, about 11 MB), `~/code/whisper-api/.idea/.idea.ConnectedId.Whisper/.idea/shelf/` (1 shelf, Sep 2024) | Already in the NAS archive with the rest of `~/code`. `procforge` has an empty shelf marker only |
| Per-solution user settings | `*.sln.DotSettings.user` in `new/WhenCanYouDo` and `procforge/samples/expense-claims` | In the NAS archive |

Do **not** copy `rider.vmoptions`: it contains Toolbox-specific flags. Set the heap again
through **Help > Change Memory Settings** (it was 4096 MB).

## 3. Reinstall

**Rider:** `cask "rider"` in the Brewfile. Sign in with the JetBrains Account to licence
it; the `rider.key` and `plugin_*.license` files do not need copying.

**Plugins installed by hand** (sync should bring these back; this is the checklist):

| Plugin | ID | Version here |
|---|---|---|
| IdeaVim | `IdeaVIM` | 2.47.3 |
| IdeaVim-EasyMotion | `org.jetbrains.IdeaVim-EasyMotion` | 1.16 |
| AceJump | `AceJump` | 3.8.22 |
| Which-Key | `eu.theblob42.idea.whichkey` | 0.11.2 (installed as a loose jar) |
| Gruvbox Theme | `com.github.lonre.gruvbox-intellij-theme` | 0.7.1 |
| Aspire | `me.rafaelldi.aspire` | 2.8.1 |
| Claude Code | `com.anthropic.code.plugin` | 0.1.14-beta |
| .ignore | `mobi.hsz.idea.gitignore` | 4.5.7 |
| Nx Console | `dev.nx.console` | 1.61.1 |
| OpenTelemetry | `com.jetbrains.opentelemetry` | 2.1.5 |
| Heap Allocations Viewer | `com.intellij.resharper.HeapAllocationsViewer` | 2026.2.0 |
| Structured Logging | `com.intellij.resharper.StructuredLogging` | 2026.2.2 |
| Database Projects | `com.jetbrains.sqlproj` | 0.1.12 |
| JetBrains AI Assistant | `com.intellij.ml.llm` | 262.10968.223 |

Disabled here: EF Core (`me.seclerp.rider.plugins.efcore`).

The rest of the plugins folder is JetBrains bundled plugins that updated themselves
(Docker, Kubernetes, GitHub, GitLab, HTTP Client, Vue, React and so on). Nothing to do.

MoqComplete, Azure Toolkit for Rider, PowerShell and UnrealLink were installed in August
2026 but are not installed now; they were removed from `rider-plugins.md` on 2026-12-27.

**IdeaVim extensions in `.ideavimrc`:**

| `set` line | Provided by | Status |
|---|---|---|
| surround, commentary, multiple-cursors, textobj-entire, exchange, highlightedyank, argtextobj, textobj-indent, ideajoin | Bundled with IdeaVim | OK |
| easymotion | IdeaVim-EasyMotion + AceJump | Installed |
| which-key | Which-Key | Installed |
| quickscope | IdeaVim-Quickscope plugin | **Not installed**, in Rider or the remote-dev client. The `set quickscope` line currently does nothing |

**.NET** (see the Brewfile: `dotnet-sdk@8`, `dotnet-sdk@10`):

- SDKs here: 7.0.200, 8.0.100, 9.0.306, 10.0.201
- Runtimes here: .NET 6.0.15, 7.0.3 / 7.0.12 / 7.0.20, 8.0.0, 9.0.10 / 9.0.12, 10.0.5;
  ASP.NET Core 7.0.3, 8.0.0, 9.0.10, 10.0.5
- Global tools: `dotnet-ef` 7.0.9, `easydotnet` 3.4.11, `roslyn-language-server`
  5.9.0-1.26303.1 (installed by `bootstrap.sh`)
- No workloads installed. No `global.json` in any repo under `~/code`, so nothing pins
  an SDK. Two projects still target .NET 7, which the new Mac will not have a runtime for.

**NuGet:**

- `~/.nuget/NuGet/NuGet.Config` has one feed: `nuget.org` ->
  `https://api.nuget.org/v3/index.json`. No credentials section. The default file NuGet
  creates is identical, so there is nothing to copy.
- The Azure Artifacts credential provider **is** installed
  (`~/.nuget/plugins/netcore/CredentialProvider.Microsoft`). No repo under `~/code`
  references an Azure Artifacts feed, so reinstall it only when a project needs it.

## 4. Recreate

**Database data sources:** none. No `dataSources.xml` exists in any project or in the
global config, so there is nothing to carry.

**Scratches and consoles:** none, in either config dir.

**Run configurations that exist only in `.idea/workspace.xml`** (no repo has a `.run/`
folder or `.idea/runConfigurations/`, and no `workspace.xml` is tracked by git):

| Repo | Config | Type | Regenerated by Rider? |
|---|---|---|---|
| `whisper-api` | `Whisper.AzureFunctions.Enrich`, `.BeaconUpdateProcessor`, `.BeaconUpdateSplit` | Azure Functions (run + host) | No. Needs the Azure Toolkit plugin |
| `whisper-api` | `ConnectedId.Whisper.QueueWorker/Dockerfile` | Docker | No |
| `whisper-api` | `Whisper.Api`, `PhoneApi`, `QueueWorker`, `WorkerService` (http/https) | Launch settings | Yes, from `launchSettings.json` |
| `connectedid` | `Whisper` | JavaScript debug | No |
| `connectedid` | Jest tests, `whisperapi-generate-client` and others | Temporary | Not worth keeping |
| `procforge` | `ProcForge.Designer.Api`, `ProcForge.Generator`, `ProcForge.Workbench` | .NET project | No |
| `procforge/samples/expense-claims` | `ExpenseClaims.Api` (http/https) | Launch settings | Yes |
| `Patterns` | `Patterns` | .NET project | No |
| `whencanyoudo`, `new/WhenCanYouDo` | `webapi` / `Poll.Api` (http/https), `angularapp: start` | Launch settings, npm | Yes |

The `workspace.xml` files are in the NAS archive. To keep any config for good, tick
**Store as project file** in the run configuration dialog, which writes it to `.run/`
where git can track it.

**Remote development:** re-add the `devbox` SSH target, and install the client-side
plugins (IdeaVim, EasyMotion, AceJump, Which-Key, Gruvbox) in the remote-dev client the
first time it connects.
