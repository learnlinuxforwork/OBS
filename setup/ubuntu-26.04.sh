#!/usr/bin/env bash
# Ubuntu 26.04 LTS: install OBS (official OBS PPA) + Intel GPU encoding drivers,
# then restore the OBS config. Run as your normal user (it uses sudo).
#
#   ./setup/ubuntu-26.04.sh [--cpu-encoder] [--virtual-camera]
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/os-check.sh"
os_check
[ "$OS_KIND" = ubuntu ] || { echo "This script is for Ubuntu 26.04. Use ./setup/install.sh instead." >&2; exit 1; }

VCAM=0; RESTORE_ARGS=()
for a in "$@"; do
    case "$a" in
        --virtual-camera) VCAM=1 ;;
        --cpu-encoder)    RESTORE_ARGS+=("$a") ;;
        *) echo "unknown option: $a" >&2; exit 2 ;;
    esac
done

sudo apt-get update
sudo apt-get install -y software-properties-common
[ "$ARCH" = x86_64 ] && sudo add-apt-repository -y multiverse   # intel-media-va-driver-non-free
# The OBS project's PPA only builds for x86_64; ARM uses Ubuntu's own OBS.
[ "$ARCH" = x86_64 ] && sudo add-apt-repository -y ppa:obsproject/obs-studio
sudo apt-get update
sudo apt-get install -y obs-studio ffmpeg python3 vainfo v4l-utils pipewire-pulse curl
if [ "$ARCH" = x86_64 ]; then
    # Intel QuickSync encoding (Intel GPUs only, x86_64 only)
    sudo apt-get install -y intel-media-va-driver-non-free libmfx-gen1.2
else
    echo "ARM computer: no Intel QuickSync, so OBS will record with x264 on the CPU."
    [[ " ${RESTORE_ARGS[*]} " == *" --cpu-encoder "* ]] || RESTORE_ARGS+=(--cpu-encoder)
fi

if [ "$VCAM" = 1 ]; then
    # OBS Virtual Camera. With Secure Boot on, Ubuntu asks you to set a
    # one-time password and confirm it in the blue MOK screen at the next boot.
    sudo apt-get install -y v4l2loopback-dkms
    echo 'options v4l2loopback devices=1 video_nr=10 card_label="OBS Virtual Camera" exclusive_caps=1' |
        sudo tee /etc/modprobe.d/obs-virtual-camera.conf >/dev/null
    echo v4l2loopback | sudo tee /etc/modules-load.d/obs-virtual-camera.conf >/dev/null
    sudo modprobe v4l2loopback || echo "Note: the virtual camera loads after a reboot."
fi

# Webcam background removal (black background). Installed per user, not with apt:
# its .deb would make apt remove the PPA's OBS (see the script for why).
"$HERE/install-background-removal.sh" "$HOME/.config/obs-studio"

"$HERE/restore-config.sh" "$HOME/.config/obs-studio" "${RESTORE_ARGS[@]}"

echo
echo "Hardware encoders found by the Intel driver:"
vainfo 2>/dev/null | grep -E 'VAProfile(H264|HEVC).*EncSlice' | head -4 || \
    echo "  none - rerun with --cpu-encoder to record with x264 instead"
echo
echo "Check everything with:  ./setup/check.sh"
