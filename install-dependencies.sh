#!/usr/bin/env bash
# Install the tools needed to BUILD Axiom ISOs (Arch Linux / CachyOS host only).
#
#   sudo scripts/install-dependencies.sh [--yes]
#
# Imports the CachyOS repository signing key. The fingerprint below must be verified against
# the CachyOS documentation before you accept it.
set -euo pipefail

CACHYOS_KEY="F3B607488DB35A47"
die() { echo "install-dependencies: ERROR: $*" >&2; exit 1; }

assume_yes=no
[[ "${1:-}" == "--yes" ]] && assume_yes=yes

[[ -f /etc/arch-release ]] || die "Arch-based host required. On other systems build inside an archlinux container (docs/building.md)."
[[ $EUID -eq 0 ]] || die "run as root (sudo)"

pacman -S --needed --noconfirm \
    archiso mkinitcpio-archiso squashfs-tools libisoburn dosfstools mtools grub git \
    qemu-desktop edk2-ovmf shellcheck python python-pytest python-yaml

if ! pacman-key --list-keys "$CACHYOS_KEY" > /dev/null 2>&1; then
    echo "About to import and locally sign the CachyOS key: $CACHYOS_KEY"
    echo "Verify this fingerprint at https://wiki.cachyos.org before continuing."
    if [[ "$assume_yes" != yes ]]; then
        read -r -p "Trust this key? [y/N] " reply
        [[ "$reply" =~ ^[Yy]$ ]] || die "key not trusted; cannot build with the CachyOS repository"
    fi
    pacman-key --recv-keys "$CACHYOS_KEY" --keyserver keyserver.ubuntu.com
    pacman-key --lsign-key "$CACHYOS_KEY"
fi
echo "dependencies installed"
