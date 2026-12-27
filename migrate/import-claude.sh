#!/bin/bash
# ============================================================================
# Restore Claude Code state exported by export-claude.sh.
# ============================================================================
#   ./migrate/import-claude.sh [archive.tgz]    (default: ~/claude-migration.tgz)
#
# Sessions are filed under the absolute path of the directory they ran in, so
# they only resume if the new Mac uses the same username and the same project
# paths (~/code/..., ~/.dotfiles). Run before first launching Claude Code, or
# existing files are kept and the archived copy is skipped.
# Afterwards: run `claude`, then /login (the token lives in the Keychain and
# is not in the archive), then `claude --resume` from the project directory.
# ============================================================================
set -euo pipefail

IN="${1:-$HOME/claude-migration.tgz}"
[ -f "$IN" ] || { echo "No archive at $IN"; exit 1; }

if [ "$(tar -tzf "$IN" | head -1)" != ".claude/" ]; then
    echo "$IN does not look like a claude export"; exit 1
fi

# -k: never overwrite. Keeps the settings.json/themes symlinks that stow made,
# and anything a fresh Claude Code install has already written.
tar -xzkf "$IN" -C "$HOME" 2> /dev/null || true

echo "✅ Restored into ~/.claude ($(find "$HOME/.claude/projects" -name '*.jsonl' | wc -l | tr -d ' ') session files)"
echo "   Next: run 'claude', then /login, then 'claude --resume' in a project directory."
