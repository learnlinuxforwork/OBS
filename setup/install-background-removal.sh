#!/usr/bin/env bash
# Installs the obs-backgroundremoval plugin (blacks out the webcam background)
# into OBS's per-user plugin folder, so apt never sees it.
#
#   install-background-removal.sh [<obs-config-dir>]     (default ~/.config/obs-studio)
#
# Why not `apt install ./obs-backgroundremoval_*.deb`: the .deb depends on
# Ubuntu's libobs0t64, which conflicts with obs-studio from the OBS PPA, so apt
# silently REMOVES OBS to install it. Unpacking the plugin library by hand
# avoids that, and it works with both the PPA's OBS and Ubuntu's own OBS.
set -euo pipefail

VERSION=2.1.0
CONF="${1:-$HOME/.config/obs-studio}"
case "$(uname -m)" in
    x86_64)  DEB_ARCH=amd64 SHA=543110bdd7e39b5ebcd6b5c784cf8b28089c8647bc3bf701091a98aaf8e2f5f8 ;;
    aarch64) DEB_ARCH=arm64 SHA=63ec291233ca63cd19b556a9196c21fb0bc06e861e2fed6e2e5542b75871230a ;;
    *) echo "No obs-backgroundremoval build for $(uname -m); skipping." >&2; exit 0 ;;
esac
DEB="obs-backgroundremoval_${VERSION}-1_${DEB_ARCH}.deb"
URL="https://github.com/royshil/obs-backgroundremoval/releases/download/${VERSION}/${DEB}"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
curl -fsSL -o "$TMP/$DEB" "$URL"
echo "$SHA  $TMP/$DEB" | sha256sum -c --quiet - || { echo "Checksum mismatch for $DEB; not installing." >&2; exit 1; }
dpkg-deb -x "$TMP/$DEB" "$TMP/x" 2>/dev/null || (cd "$TMP" && ar x "$DEB" && mkdir x && tar -xf data.tar.* -C x)

DEST="$CONF/plugins/obs-backgroundremoval"
mkdir -p "$DEST/bin/64bit" "$DEST/data"
install -m 0644 "$TMP"/x/usr/lib/*/obs-plugins/obs-backgroundremoval.so "$DEST/bin/64bit/"
echo "Background removal plugin $VERSION installed to $DEST"
