# shellcheck shell=bash
# Sourced by the setup scripts. Sets OS_KIND to ubuntu, rhel, rocky or nixos,
# or stops with a clear message on anything else.
#
# Supported (and the only systems these scripts are tested on):
#   Ubuntu 26.04 LTS · RHEL 10.2 or newer 10.x · Rocky Linux 10.x · NixOS 26.05 or newer
#   on x86_64 (Intel/AMD) or aarch64 (ARM). Sets ARCH to x86_64 or aarch64.

os_check() {
    # shellcheck disable=SC1091
    . /etc/os-release
    local ver="${VERSION_ID:-0}" major minor
    major="${ver%%.*}"
    minor="${ver#*.}"; [ "$minor" = "$ver" ] && minor=0
    case "${ID:-}" in
        ubuntu) [ "$ver" = "26.04" ] && OS_KIND=ubuntu ;;
        rhel)   [ "$major" = 10 ] && [ "${minor%%.*}" -ge 2 ] && OS_KIND=rhel ;;
        rocky)  [ "$major" = 10 ] && OS_KIND=rocky ;;
        nixos)  if [ "$major" -gt 26 ] || { [ "$major" = 26 ] && [ "${minor%%.*}" -ge 5 ]; }; then OS_KIND=nixos; fi ;;
    esac
    if [ -z "${OS_KIND:-}" ]; then
        echo "Unsupported system: ${PRETTY_NAME:-unknown}." >&2
        echo "Supported: Ubuntu 26.04 LTS, RHEL 10.2, Rocky Linux 10, NixOS 26.05." >&2
        exit 1
    fi
    ARCH="$(uname -m)"
    case "$ARCH" in
        x86_64|aarch64) ;;
        *) echo "Only x86_64 (Intel/AMD) and aarch64 (ARM) are supported (found: $ARCH)." >&2; exit 1 ;;
    esac
    if [ "$(id -u)" -eq 0 ]; then
        echo "Run this as your normal user, not root. It uses sudo when it needs to." >&2
        exit 1
    fi
}
