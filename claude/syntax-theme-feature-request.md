# [FEATURE] Custom themes should be able to override the diff syntax-highlighting palette

### Problem Statement

Custom themes (`"theme": "custom:my-theme"` with a theme JSON in `~/.claude/themes/`) can override diff backgrounds (`diffAdded`, `diffRemoved`, …) and all UI colors, but the syntax-highlighting palette used *inside* diffs is hardcoded in the binary and ignores the theme entirely:

- Any theme whose name contains `"dark"` gets a fixed Monokai Extended scope palette; every other theme gets a fixed GitHub-light palette (selection is by substring match on the theme name, not the theme's `base` field).
- In both palettes, `comment` and `meta` tokens are a low-contrast grey — `rgb(117,113,94)` on dark, `rgb(150,152,150)` on light. On the added-line green background (and on dimmed/soft-contrast backgrounds generally) comments are very hard to read.
- None of the theme override keys apply to these scope colors, and `CLAUDE_CODE_SYNTAX_HIGHLIGHT` / `syntaxHighlightingDisabled` is all-or-nothing: the only way to get readable comments is to lose syntax highlighting completely.

Observed in v2.1.227 (macOS arm64).

### Proposed Solution

Let custom theme JSON files optionally override syntax scope colors, falling back to the current built-in palettes:

```json
{
  "name": "GitHub Dark Dimmed",
  "base": "dark",
  "overrides": { "...": "existing keys" },
  "syntax": {
    "comment": "#768390",
    "keyword": "#f47067",
    "string": "#96d0ff"
  }
}
```

Related improvements while in this area:

1. Pick the built-in palette from the custom theme's `base` field rather than substring-matching the theme name (a custom theme named e.g. `custom:nightfall` with `"base": "dark"` currently gets the light palette).
2. Consider raising the default comment/meta contrast — grey-on-green added lines fail WCAG contrast in both built-in palettes.

### Alternative Solutions

- `syntaxHighlightingDisabled: true` — works but removes all highlighting.
- Patching the color literals in the binary — works but is reverted by every auto-update.

### Additional Context

Related: #48636 asks for customizable snippet colors generally; this request is scoped to the diff renderer's palette and to making the existing custom-theme system cover it, which didn't exist when that issue was filed.
