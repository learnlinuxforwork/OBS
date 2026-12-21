#!/usr/bin/env bash
# RHEL 10.2 / Rocky Linux 10: install OBS from Flathub (the build the OBS project
# supports on Linux) with the Intel VA-API driver extension, then restore the OBS
# config. Run as your normal user (it uses sudo for dnf only).
#
#   ./setup/rhel-rocky-10.sh [--cpu-encoder] [--virtual-camera]
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/os-check.sh"
os_check
case "$OS_KIND" in rhel|rocky) ;; *) echo "This script is for RHEL 10.2 or Rocky Linux 10. Use ./setup/install.sh instead." >&2; exit 1 ;; esac

if [ "$ARCH" = aarch64 ]; then
    echo "OBS isn't available for RHEL or Rocky Linux on ARM (aarch64):" >&2
    echo "Flathub only builds OBS for x86_64, and EPEL and RPM Fusion don't package it." >&2
    echo "On an ARM computer, use Ubuntu 26.04 or NixOS 26.05 instead; both are supported." >&2
    exit 1
fi

VCAM=0; RESTORE_ARGS=(--flatpak)
for a in "$@"; do
    case "$a" in
        --virtual-camera) VCAM=1 ;;
        --cpu-encoder)    RESTORE_ARGS+=("$a") ;;
        *) echo "unknown option: $a" >&2; exit 2 ;;
    esac
done

if [ "$OS_KIND" = rhel ] && ! sudo subscription-manager status >/dev/null 2>&1 && ! sudo rhc status >/dev/null 2>&1; then
    echo "This RHEL system isn't registered, so dnf can't download packages." >&2
    echo "Register it first:  sudo rhc connect   (or: sudo subscription-manager register)" >&2
    exit 1
fi

APP=com.obsproject.Studio
sudo dnf install -y flatpak python3 pipewire xdg-desktop-portal

# Webcam tools (v4l2-ctl, used by check.sh) live in CodeReady Builder (CRB).
# Optional: OBS works without them. (EL10 has no vainfo package.)
if [ "$OS_KIND" = rocky ]; then
    sudo dnf install -y dnf-plugins-core && sudo dnf config-manager --set-enabled crb || true
else
    sudo subscription-manager repos --enable "codeready-builder-for-rhel-10-$ARCH-rpms" || true
fi
sudo dnf install -y v4l-utils || echo "Note: v4l-utils isn't available; ./setup/check.sh will skip the webcam format check."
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

# Webcam background removal (black background), as a Flatpak extension.
flatpak install --user -y --noninteractive flathub com.obsproject.Studio.Plugin.BackgroundRemoval ||
    echo "Note: could not install the background removal plugin."

# Let the Flatpak see webcams and the virtual camera (/dev/video*).
flatpak override --user --device=all "$APP"

if [ "$VCAM" = 1 ]; then
    # RHEL and Rocky don't ship v4l2loopback; it comes from RPM Fusion (akmod).
    if [ "$OS_KIND" = rocky ]; then
        sudo dnf install -y epel-release
    else
        sudo dnf install -y https://dl.fedoraproject.org/pub/epel/epel-release-latest-10.noarch.rpm
    fi
    if sudo dnf install -y https://mirrors.rpmfusion.org/free/el/rpmfusion-free-release-10.noarch.rpm &&
       sudo dnf install -y akmod-v4l2loopback; then
        echo 'options v4l2loopback devices=1 video_nr=10 card_label="OBS Virtual Camera" exclusive_caps=1' |
            sudo tee /etc/modprobe.d/obs-virtual-camera.conf >/dev/null
        echo v4l2loopback | sudo tee /etc/modules-load.d/obs-virtual-camera.conf >/dev/null
        echo "Virtual camera installed: it loads after a reboot."
    else
        echo "Note: v4l2loopback isn't available for this kernel yet; the virtual camera was skipped."
    fi
fi

"$HERE/restore-config.sh" "$HOME/.var/app/$APP/config/obs-studio" "${RESTORE_ARGS[@]}"

echo
echo "Start OBS with:  flatpak run $APP"
echo "Check everything with:  ./setup/check.sh"
echo "If QuickSync isn't found, rerun this script with --cpu-encoder."
