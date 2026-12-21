#!/usr/bin/env bash
# Removes what setup/install.sh installed. Your OBS settings are kept unless you
# add --purge (they're backed up to your home folder first either way).
#
#   ./setup/uninstall.sh [--purge]
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/os-check.sh"
os_check
PURGE=0; [ "${1:-}" = --purge ] && PURGE=1

APP=com.obsproject.Studio
case "$OS_KIND" in
    ubuntu)
        sudo apt-get remove -y obs-studio v4l2loopback-dkms || true
        sudo add-apt-repository -y --remove ppa:obsproject/obs-studio || true
        CONF="$HOME/.config/obs-studio" ;;
    rhel|rocky)
        command -v flatpak >/dev/null && flatpak uninstall --user -y "$APP" || true
        sudo dnf remove -y akmod-v4l2loopback 2>/dev/null || true
        CONF="$HOME/.var/app/$APP/config/obs-studio" ;;
    nixos)
        if grep -q '\./obs\.nix' /etc/nixos/configuration.nix; then
            sudo cp /etc/nixos/configuration.nix "/etc/nixos/configuration.nix.before-obs-uninstall-$(date +%Y%m%d-%H%M%S)"
            sudo sed -i 's# \./obs\.nix##' /etc/nixos/configuration.nix
            sudo nixos-rebuild switch
        fi
        sudo rm -f /etc/nixos/obs.nix /etc/nixos/obs-settings.nix
        CONF="$HOME/.config/obs-studio" ;;
esac
rm -rf "$HOME/.config/obs-studio/plugins/obs-backgroundremoval"
[ "$OS_KIND" = rhel ] || [ "$OS_KIND" = rocky ] && command -v flatpak >/dev/null &&
    flatpak uninstall --user -y com.obsproject.Studio.Plugin.BackgroundRemoval 2>/dev/null || true
sudo rm -f /etc/modprobe.d/obs-virtual-camera.conf /etc/modules-load.d/obs-virtual-camera.conf

if [ "$PURGE" = 1 ] && [ -d "$CONF" ]; then
    saved="$HOME/obs-config-before-uninstall-$(date +%Y%m%d-%H%M%S).tar.gz"
    (umask 077; tar -czf "$saved" -C "$(dirname "$CONF")" "$(basename "$CONF")")
    rm -rf "$CONF"
    echo "Settings backed up to $saved and removed."
fi
echo "OBS removed."
