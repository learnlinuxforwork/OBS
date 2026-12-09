#!/usr/bin/env bash
# Restore the OBS config backup into an OBS config directory.
#
#   restore-config.sh <obs-config-dir> [--flatpak] [--cpu-encoder]
#
#   --flatpak      Flatpak OBS has no libfdk AAC; use FFmpeg AAC instead.
#   --cpu-encoder  Record with x264 (CRF 17) instead of Intel QuickSync.
#
# Logins (YouTube account, stream key) already in the target are kept.
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
BACKUP="$(ls "$REPO"/backup/obs-config-backup-*-nosecrets.tar.gz | sort | tail -1)"
DST="${1:?usage: restore-config.sh <obs-config-dir> [--flatpak] [--cpu-encoder]}"
shift
FLATPAK=0
CPU=0
for a in "$@"; do
    case "$a" in
        --flatpak) FLATPAK=1 ;;
        --cpu-encoder) CPU=1 ;;
        *) echo "unknown option: $a" >&2; exit 2 ;;
    esac
done

if pgrep -x obs >/dev/null; then
    echo "OBS is running - close it first (it overwrites its config on exit)." >&2
    exit 1
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
# Unpack with Python's tarfile 'data' filter: refuses paths outside $TMP.
python3 - "$BACKUP" "$TMP" <<'EOF'
import sys, tarfile
with tarfile.open(sys.argv[1]) as t:
    t.extractall(sys.argv[2], filter='data')
EOF
NEW="$TMP/obs-studio"

# Fill in this user's home folder
grep -rl '@HOME@' "$NEW" | while read -r f; do
    sed -i "s|@HOME@|$HOME|g" "$f"
done
mkdir -p "$HOME/Videos"

python3 - "$NEW" "$DST" "$FLATPAK" "$CPU" <<'EOF'
import json, os, re, sys
new, dst, flatpak, cpu = sys.argv[1], sys.argv[2], sys.argv[3] == '1', sys.argv[4] == '1'
prof = os.path.join(new, 'basic/profiles/Untitled')

def set_ini(path, section, key, value):
    out, sec, done = [], None, False
    for line in open(path).read().split('\n'):
        m = re.match(r'^\[(.+)\]$', line)
        if m:
            sec = m.group(1)
        if sec == section and line.startswith(key + '='):
            line, done = f'{key}={value}', True
        out.append(line)
    if not done:
        raise SystemExit(f'{key} not found in [{section}]')
    open(path, 'w').write('\n'.join(out))

ini = os.path.join(prof, 'basic.ini')
if flatpak:
    set_ini(ini, 'AdvOut', 'RecAudioEncoder', 'ffmpeg_aac')
    set_ini(ini, 'AdvOut', 'AudioEncoder', 'ffmpeg_aac')
if cpu:
    set_ini(ini, 'AdvOut', 'RecEncoder', 'obs_x264')
    json.dump({'rate_control': 'CRF', 'crf': 17, 'preset': 'faster', 'profile': 'high',
               'keyint_sec': 2}, open(os.path.join(prof, 'recordEncoder.json'), 'w'))

# Carry over local logins that are not in the backup
old_prof = os.path.join(dst, 'basic/profiles/Untitled')
old_ini = os.path.join(old_prof, 'basic.ini')
if os.path.exists(old_ini):
    keep, sec = [], None
    for line in open(old_ini).read().split('\n'):
        m = re.match(r'^\[(.+)\]$', line)
        if m:
            sec = m.group(1)
        if sec in ('YouTube', 'Auth') or (sec or '').startswith('YouTube - '):
            keep.append(line)
    if keep:
        open(ini, 'a').write('\n\n' + '\n'.join(keep) + '\n')
old_svc = os.path.join(old_prof, 'service.json')
if os.path.exists(old_svc):
    old = json.load(open(old_svc)).get('settings', {})
    svc_path = os.path.join(prof, 'service.json')
    svc = json.load(open(svc_path))
    for k in ('key', 'stream_key_link'):
        if k in old:
            svc.setdefault('settings', {})[k] = old[k]
    json.dump(svc, open(svc_path, 'w'), indent=4)
EOF

if [ -d "$DST" ] && [ -n "$(ls -A "$DST" 2>/dev/null)" ]; then
    saved="$HOME/obs-config-before-restore-$(date +%Y%m%d-%H%M%S).tar.gz"
    (umask 077; tar -czf "$saved" -C "$(dirname "$DST")" "$(basename "$DST")")
    echo "Saved your previous OBS config to $saved"
fi

mkdir -p "$DST"
cp -r "$NEW"/. "$DST"/
echo "OBS config restored to $DST"
