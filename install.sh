#!/usr/bin/env bash
# Install this OBS setup into ~/.config/obs-studio.
# Your existing stream key / YouTube login are kept if already present.
set -euo pipefail

SRC="$(cd "$(dirname "$0")" && pwd)/config/basic"
DST="$HOME/.config/obs-studio/basic"

if pgrep -x obs >/dev/null; then
    echo "OBS is running - close it first (it overwrites its config on exit)." >&2
    exit 1
fi

mkdir -p "$DST/profiles/Untitled" "$DST/scenes"

if [ -d "$DST" ] && [ -n "$(ls -A "$DST" 2>/dev/null)" ]; then
    backup="$HOME/obs-config-before-install-$(date +%Y%m%d-%H%M%S).tar.gz"
    (umask 077; tar -czf "$backup" -C "$HOME/.config" obs-studio/basic)
    echo "Backed up current config to $backup"
fi

prof="$DST/profiles/Untitled"
cp "$SRC/profiles/Untitled/recordEncoder.json" "$SRC/profiles/Untitled/streamEncoder.json" "$prof/"
cp "$SRC/scenes/Untitled.json" "$DST/scenes/Untitled.json"

# Keep the local account sections ([YouTube], [Auth], ...) that are not in the repo
if [ -f "$prof/basic.ini" ]; then
    python3 - "$SRC/profiles/Untitled/basic.ini" "$prof/basic.ini" <<'EOF'
import re, sys
new, old = sys.argv[1], sys.argv[2]
keep, cur = [], None
for line in open(old).read().split('\n'):
    m = re.match(r'^\[(.+)\]$', line)
    if m:
        cur = m.group(1)
    if cur in ('YouTube', 'Auth') or (cur or '').startswith('YouTube - '):
        keep.append(line)
text = open(new).read().rstrip('\n')
open(old, 'w').write(text + ('\n\n' + '\n'.join(keep) if keep else '') + '\n')
EOF
else
    cp "$SRC/profiles/Untitled/basic.ini" "$prof/basic.ini"
fi

# Only install service.json if none exists, so the local stream key is preserved
[ -f "$prof/service.json" ] || cp "$SRC/profiles/Untitled/service.json" "$prof/service.json"

echo "Installed. Start OBS and check Settings -> Output -> Recording."
