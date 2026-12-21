#!/usr/bin/env bash
# Checks that OBS is ready to record: OS, OBS installed, Intel QuickSync encoder,
# webcam (MJPEG 1080p60), microphone, virtual camera and the restored settings.
# Read-only: changes nothing. Prints OK / WARN / FAIL lines.
#
#   ./setup/check.sh
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/os-check.sh"
os_check

ok()   { printf '  [ OK ] %s\n' "$*"; }
warn() { printf '  [WARN] %s\n' "$*"; WARNS=$((WARNS+1)); }
fail() { printf '  [FAIL] %s\n' "$*"; FAILS=$((FAILS+1)); }
WARNS=0; FAILS=0
. /etc/os-release

echo "OBS setup check"
ok "OS: ${PRETTY_NAME:-unknown}"

APP=com.obsproject.Studio
if [ "$OS_KIND" = rhel ] || [ "$OS_KIND" = rocky ]; then
    CONF="$HOME/.var/app/$APP/config/obs-studio"
    if flatpak info --user "$APP" >/dev/null 2>&1; then
        ok "OBS installed (Flatpak $(flatpak info --user "$APP" | awk '/Version:/{print $2}'))"
    else
        fail "OBS isn't installed: run ./setup/install.sh"
    fi
else
    CONF="$HOME/.config/obs-studio"
    if command -v obs >/dev/null; then ok "OBS installed ($(obs --version 2>/dev/null | head -1))"
    else fail "OBS isn't installed: run ./setup/install.sh"; fi
fi

if [ -f "$CONF/basic/profiles/Untitled/basic.ini" ]; then
    # The recording encoder lives in the [AdvOut] section (Advanced output mode).
    enc=$(awk -F= '/^\[/{sec=$0} sec=="[AdvOut]" && /^RecEncoder=/{print $2; exit}' "$CONF/basic/profiles/Untitled/basic.ini")
    ok "Settings restored ($CONF, recording encoder: ${enc:-unknown})"
else
    fail "Settings not restored: run ./setup/install.sh"
    enc=""
fi

if [ "$ARCH" != aarch64 ] && command -v vainfo >/dev/null; then
    if vainfo 2>/dev/null | grep -q 'VAProfileH264.*EncSlice'; then
        ok "Intel QuickSync H.264 hardware encoder found"
    elif [ "$enc" = obs_x264 ]; then
        ok "No hardware encoder, and OBS is set to x264 (CPU)"
    else
        fail "No hardware H.264 encoder: rerun ./setup/install.sh --cpu-encoder"
    fi
elif [ "$ARCH" = aarch64 ]; then
    if [ "$enc" = obs_x264 ]; then ok "ARM computer: OBS records with x264 (CPU)"
    else fail "ARM computer, but OBS isn't set to x264: rerun ./setup/install.sh --cpu-encoder"; fi
elif log=$(ls -t "$CONF"/logs/* 2>/dev/null | head -1) && [ -n "$log" ]; then
    if grep -q 'QuickSync H.264' "$log"; then ok "OBS found the QuickSync H.264 encoder (from its last log)"
    elif [ "$enc" = obs_x264 ]; then ok "OBS is set to x264 (CPU)"
    else warn "OBS's last log doesn't mention QuickSync: if recording fails, rerun with --cpu-encoder"; fi
else
    warn "Can't check the GPU encoder yet: open OBS once, then run this check again"
fi

cams=$(ls /dev/video* 2>/dev/null | wc -l)
if [ "$cams" -gt 0 ]; then
    if command -v v4l2-ctl >/dev/null && v4l2-ctl --list-devices 2>/dev/null | grep -qi 'N960E'; then
        dev=$(v4l2-ctl --list-devices 2>/dev/null | awk '/N960E/{getline; print $1; exit}')
        if v4l2-ctl -d "$dev" --list-formats-ext 2>/dev/null | grep -A40 MJPG | grep -q '1920x1080'; then
            ok "Webcam: NexiGo N960E with MJPEG 1920x1080 ($dev)"
        else
            warn "Webcam: NexiGo N960E found, but MJPEG 1080p wasn't listed"
        fi
    else
        warn "Webcam found, but not the NexiGo N960E: reselect it in the Video Capture source"
    fi
else
    warn "No webcam found: plug it in"
fi

if [ -f "$CONF/plugins/obs-backgroundremoval/bin/64bit/obs-backgroundremoval.so" ] ||
   ls /usr/lib/*/obs-plugins/obs-backgroundremoval.so >/dev/null 2>&1 ||
   flatpak info --user com.obsproject.Studio.Plugin.BackgroundRemoval >/dev/null 2>&1 ||
   grep -qs obs-backgroundremoval /etc/nixos/obs.nix; then
    ok "Background removal plugin installed (black webcam background)"
else
    warn "Background removal plugin missing: rerun ./setup/install.sh"
fi

if command -v pactl >/dev/null && pactl list short sources 2>/dev/null | grep -vq monitor; then
    ok "Microphone found"
else
    warn "No microphone found"
fi

if [ -e /sys/module/v4l2loopback ]; then ok "Virtual camera module loaded"
else warn "Virtual camera not set up (optional: rerun with --virtual-camera)"; fi

echo
if [ "$FAILS" -gt 0 ]; then echo "  $FAILS check(s) failed."; exit 1
elif [ "$WARNS" -gt 0 ]; then echo "  Ready to record, with $WARNS warning(s)."
else echo "  All checks passed. Ready to record."; fi
