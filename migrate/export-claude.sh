#!/bin/bash
# ============================================================================
# Export Claude Code state so sessions can be resumed on another Mac.
# ============================================================================
# Run this LAST on the old Mac, after quitting every Claude Code session:
# anything said after the export is not in the archive.
#
#   ./migrate/export-claude.sh [output.tgz]     (default: ~/claude-migration.tgz)
#
# The archive holds full conversation transcripts and account details. Move it
# directly between machines (AirDrop, USB, scp). Never commit it: this repo is
# public.
# ============================================================================
set -euo pipefail

OUT="${1:-$HOME/claude-migration.tgz}"

if pgrep -x claude > /dev/null; then
    echo "⚠️  Claude Code is still running; sessions in progress may be cut short in the archive."
fi

cd "$HOME"

# Symlinks into ~/.dotfiles (settings.json, themes) are stored as links and
# skipped on import, where stow recreates them.
# Left out: caches and logs, and plugins/ (28M, re-downloaded from
# installed_plugins.json, which is kept).
tar -czf "$OUT" \
    --exclude='.claude/cache' \
    --exclude='.claude/debug' \
    --exclude='.claude/telemetry' \
    --exclude='.claude/shell-snapshots' \
    --exclude='.claude/paste-cache' \
    --exclude='.claude/ide' \
    --exclude='.claude/daemon' \
    --exclude='.claude/session-env' \
    --exclude='.claude/plugins/cache' \
    --exclude='.claude/plugins/marketplaces' \
    --exclude='.claude/plugins/store' \
    --exclude='.claude/*-cache.json' \
    --exclude='.DS_Store' \
    .claude .claude.json

chmod 600 "$OUT"
echo "✅ Wrote $OUT ($(du -h "$OUT" | cut -f1))"
echo "   Restore on the new Mac with: ~/.dotfiles/migrate/import-claude.sh $OUT"
