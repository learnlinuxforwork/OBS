#!/usr/bin/env bash
# Ubuntu 26.04 LTS: install OBS (official OBS PPA) + Intel GPU encoding drivers,
# then restore the OBS config. Run as your normal user (it uses sudo).
#
#   ./setup/ubuntu-26.04.sh [--cpu-encoder]
set -euo pipefail

. /etc/os-release
if [ "${ID:-}" != "ubuntu" ] || [ "${VERSION_ID:-}" != "26.04" ]; then
    echo "This script is for Ubuntu 26.04 (found: ${PRETTY_NAME:-unknown})." >&2
    exit 1
fi

sudo apt-get update
sudo apt-get install -y software-properties-common
sudo add-apt-repository -y multiverse          # intel-media-va-driver-non-free
sudo add-apt-repository -y ppa:obsproject/obs-studio
sudo apt-get update
sudo apt-get install -y obs-studio ffmpeg \
    intel-media-va-driver-non-free libmfx-gen1.2 vainfo

"$(dirname "$0")/restore-config.sh" "$HOME/.config/obs-studio" "$@"

echo
echo "Hardware encoders found by the Intel driver:"
vainfo 2>/dev/null | grep -E 'VAProfile(H264|HEVC).*EncSlice' | head -4 || \
    echo "  none - rerun with --cpu-encoder to record with x264 instead"
