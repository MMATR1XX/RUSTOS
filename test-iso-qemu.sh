#!/usr/bin/env bash
# Boot-test an Axiom ISO in QEMU, emulating the target machine (2 GB RAM, 2 cores, Broadwell CPU).
#
#   scripts/test-iso-qemu.sh <file.iso> [direct|uefi] [timeout-seconds]
#
#   direct  Extracts kernel + initramfs from the ISO and boots them with a serial console.
#           PASS when systemd reports the graphical target. Fully automatic.
#   uefi    Boots through OVMF + GRUB (the real UEFI path), waits, and saves a screenshot to
#           build/qemu-uefi.ppm for a human to inspect. Not an automatic pass/fail.
#
# Without KVM, emulation is very slow; raise the timeout. Results here are from an EMULATED machine,
# not from real Broadwell hardware.
set -euo pipefail

iso="${1:-}"
mode="${2:-direct}"
timeout_s="${3:-600}"
[[ -f "$iso" ]] || { echo "usage: $0 <file.iso> [direct|uefi] [timeout]" >&2; exit 2; }
command -v qemu-system-x86_64 > /dev/null || { echo "test-iso-qemu: qemu-system-x86_64 is not installed; cannot test boot." >&2; exit 3; }

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
mkdir -p "$REPO/build"
log="$REPO/build/qemu-serial-$mode.log"
: > "$log"

if [[ -r /dev/kvm ]]; then accel=(-machine "q35,accel=kvm" -cpu host); else accel=(-machine q35 -cpu Broadwell); fi
common=(-m 2048 -smp 2 "${accel[@]}" -display none -serial "file:$log" -cdrom "$iso" -no-reboot)

case "$mode" in
    direct)
        command -v xorriso > /dev/null || { echo "xorriso required" >&2; exit 3; }
        tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
        xorriso -osirrox on -indev "$iso" -extract /arch/boot/x86_64 "$tmp/boot" > /dev/null 2>&1
        kernel="$(find "$tmp/boot" -name 'vmlinuz-*' | head -n1)"
        initrd="$(find "$tmp/boot" -name 'initramfs-*.img' | head -n1)"
        [[ -n "$kernel" && -n "$initrd" ]] || { echo "FAIL: kernel/initramfs not found in ISO" >&2; exit 1; }
        qemu-system-x86_64 "${common[@]}" -kernel "$kernel" -initrd "$initrd" \
            -append "archisobasedir=arch archisodevice=/dev/sr0 console=ttyS0,115200 systemd.log_level=info" &
        pid=$!
        ;;
    uefi)
        ovmf=""
        for f in /usr/share/edk2/x64/OVMF_CODE.4m.fd /usr/share/edk2/x64/OVMF_CODE.fd /usr/share/OVMF/OVMF_CODE.fd; do
            [[ -f "$f" ]] && { ovmf="$f"; break; }
        done
        [[ -n "$ovmf" ]] || { echo "OVMF firmware not found (package edk2-ovmf)" >&2; exit 3; }
        sock="$REPO/build/qemu-monitor.sock"
        rm -f "$sock"
        qemu-system-x86_64 "${common[@]}" -drive "if=pflash,format=raw,readonly=on,file=$ovmf" \
            -vga std -monitor "unix:$sock,server,nowait" &
        pid=$!
        sleep "$(( timeout_s < 120 ? timeout_s : 120 ))"
        if command -v socat > /dev/null; then
            echo "screendump $REPO/build/qemu-uefi.ppm" | socat - "unix-connect:$sock" > /dev/null || true
            echo "screenshot saved to build/qemu-uefi.ppm - inspect it manually"
        else
            echo "socat missing: cannot capture a screenshot"
        fi
        kill "$pid" 2> /dev/null || true
        exit 0
        ;;
    *) echo "unknown mode: $mode" >&2; exit 2 ;;
esac

deadline=$(( SECONDS + timeout_s ))
while kill -0 "$pid" 2> /dev/null && (( SECONDS < deadline )); do
    if grep -q "Reached target.*Graphical Interface" "$log"; then
        echo "PASS: reached graphical target (log: $log)"
        kill "$pid" 2> /dev/null || true
        exit 0
    fi
    sleep 3
done
kill "$pid" 2> /dev/null || true
echo "FAIL: graphical target not reached within ${timeout_s}s. Last log lines:" >&2
tail -n 25 "$log" >&2
exit 1
