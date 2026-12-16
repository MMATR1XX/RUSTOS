#!/usr/bin/env bash
# Structural validation of a built Axiom ISO (does not boot it; see test-iso-qemu.sh).
#
#   scripts/validate-iso.sh <file.iso>
set -euo pipefail

iso="${1:-}"
fail=0
check() {  # check <description> <command...>
    local desc="$1"; shift
    if "$@" > /dev/null 2>&1; then echo "PASS  $desc"; else echo "FAIL  $desc"; fail=1; fi
}

[[ -n "$iso" ]] || { echo "usage: $0 <file.iso>" >&2; exit 2; }
[[ -f "$iso" ]] || { echo "validate-iso: $iso does not exist" >&2; exit 1; }
command -v xorriso > /dev/null || { echo "validate-iso: xorriso is required" >&2; exit 1; }

listing="$(mktemp)"
trap 'rm -f "$listing"' EXIT
xorriso -indev "$iso" -find / -type f 2> /dev/null > "$listing" || true

# shellcheck disable=SC2329
has() { grep -q -- "$1" "$listing"; }

check "ISO is larger than 500 MiB"                  test "$(stat -c %s "$iso")" -gt $((500 * 1024 * 1024))
check "root filesystem image present"                has "arch/x86_64/airootfs.sfs"
check "kernel present"                               has "arch/boot/x86_64/vmlinuz-"
check "initramfs present"                            has "arch/boot/x86_64/initramfs-"
check "UEFI bootloader present"                      has "BOOTx64.EFI"
check "GRUB Axiom theme present"                     has "grub/themes/axiom/theme.txt"
check "syslinux (BIOS) configuration present"        has "syslinux/syslinux.cfg"
check "El Torito BIOS boot record"                   bash -c "xorriso -indev '$iso' -report_el_torito plain 2>/dev/null | grep -qi 'BIOS'"
check "El Torito UEFI boot record"                   bash -c "xorriso -indev '$iso' -report_el_torito plain 2>/dev/null | grep -qi 'UEFI'"
if [[ -f "$iso.sha256" ]]; then
    check "SHA-256 matches $iso.sha256"              bash -c "cd '$(dirname "$iso")' && sha256sum -c '$(basename "$iso").sha256'"
else
    echo "SKIP  no .sha256 file next to the ISO"
fi
exit "$fail"
