#!/usr/bin/env bash
# RHEL 10.2 / Rocky Linux 10: install OBS from Flathub (the build the OBS project
# supports on Linux) with the Intel VA-API driver extension, then restore the OBS
# config. Run as your normal user (it uses sudo for dnf only).
#
#   ./setup/rhel-rocky-10.sh [--cpu-encoder]
set -euo pipefail

. /etc/os-release
case "${ID:-}" in
    rhel|rocky) ;;
    *) echo "This script is for RHEL 10.2 or Rocky Linux 10 (found: ${PRETTY_NAME:-unknown})." >&2; exit 1 ;;
esac
if [ "${VERSION_ID%%.*}" != "10" ]; then
    echo "Version 10.x required (found: $VERSION_ID)." >&2
    exit 1
fi

APP=com.obsproject.Studio
sudo dnf install -y flatpak python3
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --user -y --noninteractive flathub "$APP"

# Intel QuickSync / VA-API inside the Flatpak sandbox comes from a runtime extension.
# Install the version the OBS runtime asks for; newer runtimes may already bundle it.
runtime="$(flatpak info --user --show-runtime "$APP")"
ver="$(flatpak info --user --show-metadata "$runtime" 2>/dev/null |
       awk '/^\[Extension org.freedesktop.Platform.VAAPI.Intel\]/{f=1;next} /^\[/{f=0} f&&/^version=/{sub("version=","");print;exit}')"
if [ -n "$ver" ]; then
    flatpak install --user -y --noninteractive flathub "org.freedesktop.Platform.VAAPI.Intel//$ver" ||
        echo "Note: could not install the Intel VA-API extension ($ver)."
fi

"$(dirname "$0")/restore-config.sh" "$HOME/.var/app/$APP/config/obs-studio" --flatpak "$@"

echo
echo "Start OBS with:  flatpak run $APP"
echo "Then check that QuickSync was found:"
echo "  grep -h 'QuickSync H.264' ~/.var/app/$APP/config/obs-studio/logs/* | tail -1"
echo "If nothing prints, rerun this script with --cpu-encoder."
