#!/usr/bin/env bash
# One command for every supported system: finds your OS and runs the right setup.
#
#   ./setup/install.sh [--cpu-encoder] [--virtual-camera]
#
#   --cpu-encoder     record with x264 on the CPU instead of Intel QuickSync
#   --virtual-camera  also set up the OBS Virtual Camera (v4l2loopback)
#
# Supported: Ubuntu 26.04 LTS, RHEL 10.2, Rocky Linux 10, NixOS 26.05.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/os-check.sh"
os_check

case "$OS_KIND" in
    ubuntu)     exec "$HERE/ubuntu-26.04.sh" "$@" ;;
    rhel|rocky) exec "$HERE/rhel-rocky-10.sh" "$@" ;;
    nixos)      exec "$HERE/nixos-26.05.sh" "$@" ;;
esac
