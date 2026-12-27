# Rider plugin inventory & remote-dev split

Exported 2026-08-07 from local Rider 2026.2 (Mac) + devbox backend.

## Third-party / user-installed (the ones that matter)

| Plugin | ID | Remote-dev side |
|---|---|---|
| IdeaVim | `IdeaVIM` | **Client** (frontend on Mac) |
| Which-Key | `eu.theblob42.idea.whichkey` | **Client** |
| IdeaVim-EasyMotion | `org.jetbrains.IdeaVim-EasyMotion` | **Client** |
| AceJump | `AceJump` | **Client** |
| Gruvbox Theme | `com.github.lonre.gruvbox-intellij-theme` | **Client** (themes render on frontend) |
| Heap Allocations Viewer | `com.intellij.resharper.HeapAllocationsViewer` | Host |
| Structured Logging | `com.intellij.resharper.StructuredLogging` | Host |
| Aspire | `me.rafaelldi.aspire` | Host (already installed on devbox) |
| Claude Code | `com.anthropic.code.plugin` | Host |
| .ignore | `mobi.hsz.idea.gitignore` | Host |
| Nx Console | `dev.nx.console` | Host |
| OpenTelemetry | `com.jetbrains.opentelemetry` | Host |
| JetBrains AI Assistant | `com.intellij.ml.llm` | Both (already on devbox host) |
| EF Core | `me.seclerp.rider.plugins.efcore` | (disabled locally) |

## JetBrains bundled-plugin updates (no action needed — backend ships its own)

EditorConfig, Dev Containers, Docker, Kubernetes, GraphQL, Grazie (Natural
Languages), Pug, JavaScript Debugger, MCP Server, Endpoints, Next.js, Node.js
Remote Interpreter, Properties, React, SSH Remote Run, HTTP Client,
Backup and Sync, Database Projects, Styled Components, OpenAPI, TSLint,
GitHub, GitLab, Subversion, Vite, Vue.js, Web Components, Webpack, XPathView,
YAML, Big Data Tools (3 parts).

## Stale junk (safe to delete from local plugins dir)

- `frontend` (empty remnant dir)

## Current devbox state (`~/.local/share/JetBrains/Rider2026.2`)

acejump, aspire-plugin, Gruvbox_Theme, IdeaVIM, IdeaVim-EasyMotion, ml-llm

Problem: IdeaVim/EasyMotion/AceJump/Gruvbox are on the HOST but they are
client-side plugins — IdeaVim on the host is a known cause of vim keys not
working in remote dev (YouTrack PY-72176).

Client-side plugins on the Mac (JetBrainsClient, checked 2026-12-27): IdeaVim,
IdeaVim-EasyMotion, AceJump, Which-Key, Gruvbox Theme. Which-Key is also installed in
local Rider.
