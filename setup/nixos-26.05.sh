#!/usr/bin/env bash
# NixOS 26.05: install OBS declaratively. Copies nixos/obs.nix to /etc/nixos,
# writes your choices to /etc/nixos/obs-settings.nix, adds ./obs.nix to the
# imports in configuration.nix, rebuilds, then restores the OBS config.
#
#   ./setup/nixos-26.05.sh [--cpu-encoder] [--virtual-camera]
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(cd "$HERE/.." && pwd)"
. "$HERE/os-check.sh"
os_check
[ "$OS_KIND" = nixos ] || { echo "This script is for NixOS 26.05. Use ./setup/install.sh instead." >&2; exit 1; }

CPU=false; VCAM=false; RESTORE_ARGS=()
for a in "$@"; do
    case "$a" in
        --virtual-camera) VCAM=true ;;
        --cpu-encoder)    CPU=true; RESTORE_ARGS+=("$a") ;;
        *) echo "unknown option: $a" >&2; exit 2 ;;
    esac
done

if [ "$ARCH" = aarch64 ] && [ "$CPU" = false ]; then
    echo "ARM computer: no Intel QuickSync, so OBS will record with x264 on the CPU."
    CPU=true; RESTORE_ARGS+=(--cpu-encoder)
fi

NIXOS_DIR=/etc/nixos
CONF="$NIXOS_DIR/configuration.nix"
[ -f "$CONF" ] || { echo "No $CONF found. Import nixos/obs.nix in your config by hand." >&2; exit 1; }

tmp="$(mktemp)"
cat > "$tmp" <<NIX
# Written by OBS setup/nixos-26.05.sh. Edit, then run: sudo nixos-rebuild switch
{
  learnlinuxforwork.obs = {
    cpuEncoder = $CPU;
    virtualCamera = $VCAM;
  };
}
NIX
sudo install -m 0644 "$REPO/nixos/obs.nix" "$NIXOS_DIR/obs.nix"
sudo install -m 0644 "$tmp" "$NIXOS_DIR/obs-settings.nix"
rm -f "$tmp"

backup="$CONF.before-obs-$(date +%Y%m%d-%H%M%S)"
sudo cp "$CONF" "$backup"
if ! grep -q '\./obs\.nix' "$CONF"; then
    if ! grep -q '\./hardware-configuration\.nix' "$CONF"; then
        echo "Couldn't find ./hardware-configuration.nix in the imports of $CONF." >&2
        echo "Add ./obs.nix to its imports list by hand, then rerun." >&2
        exit 1
    fi
    sudo sed -i '0,/\.\/hardware-configuration\.nix/s##./hardware-configuration.nix ./obs.nix#' "$CONF"
    echo "Added ./obs.nix to the imports in $CONF"
fi
if [ -f "$NIXOS_DIR/flake.nix" ]; then
    echo "Flake-based config: make sure your flake imports configuration.nix, and 'git add' the new files if /etc/nixos is a git repo."
fi

if ! sudo nixos-rebuild switch; then
    sudo cp "$backup" "$CONF"
    echo "nixos-rebuild failed - your previous configuration.nix was put back." >&2
    exit 1
fi

# nixpkgs' OBS has FDK AAC, so it uses the same settings as Ubuntu.
if command -v python3 >/dev/null; then
    "$HERE/restore-config.sh" "$HOME/.config/obs-studio" "${RESTORE_ARGS[@]}"
else
    nix-shell -p python3 --run "$(printf '%q ' "$HERE/restore-config.sh" "$HOME/.config/obs-studio" "${RESTORE_ARGS[@]}")"
fi

echo
echo "Check everything with:  ./setup/check.sh"
