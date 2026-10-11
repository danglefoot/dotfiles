#!/bin/bash
# Claude Code hardcodes the syntax-highlight palette used inside diffs (Monokai
# for dark themes, GitHub for light) — custom themes can't override it, and the
# comment/meta grey is unreadable on diff backgrounds. This patches the color
# literals in the binary in place (same byte length, then ad-hoc re-sign).
# Auto-updates replace the binary, so a SessionStart hook re-runs this script.
#
#   dark  comment/meta: rgb(117,113,94) -> rgb(99,131,144)  (~GitHub Dark Dimmed #768390)
#   light comment/meta: rgb(150,152,150) -> rgb(106,115,125) (GitHub #6a737d)
set -euo pipefail

bin=$(readlink -f "$HOME/.local/bin/claude")
[ -w "$bin" ] || exit 0

if ! grep -q '117,113,94' "$bin" && ! grep -q '150,152,150' "$bin"; then
  exit 0  # already patched (or upstream changed the palette)
fi

tmp="$bin.syntax-patch.$$"
python3 - "$bin" "$tmp" <<'PY'
import sys
src, dst = sys.argv[1], sys.argv[2]
data = open(src, 'rb').read()
subs = [
    (b'["comment",Hp(117,113,94)]',  b'["comment",Hp(99,131,144)]'),
    (b'["meta",Hp(117,113,94)]',     b'["meta",Hp(99,131,144)]'),
    (b'["comment",Hp(150,152,150)]', b'["comment",Hp(106,115,125)]'),
    (b'["meta",Hp(150,152,150)]',    b'["meta",Hp(106,115,125)]'),
]
for old, new in subs:
    assert len(old) == len(new), old
    if data.count(old) != 1:
        sys.exit(f'expected exactly 1 occurrence of {old!r}, found {data.count(old)}')
    data = data.replace(old, new)
open(dst, 'wb').write(data)
PY
chmod --reference="$bin" "$tmp" 2>/dev/null || chmod 755 "$tmp"
codesign --force -s - "$tmp" >/dev/null 2>&1
mv "$tmp" "$bin"
