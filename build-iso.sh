#!/usr/bin/env bash
# Build an Axiom OS ISO.
#
#   sudo scripts/build-iso.sh <lite|full> [--work DIR] [--out DIR]
#
# Requirements (checked, with exact errors): an Arch Linux / CachyOS host, root, archiso,
# a trusted CachyOS signing key, and enough free disk space. If any requirement is missing
# the script stops and NO ISO is produced. It never renames or fabricates image files.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CACHYOS_KEY="F3B607488DB35A47"
MIN_FREE_GB=15   # estimate for the work directory; not yet measured on real builds

die()  { echo "build-iso: ERROR: $*" >&2; echo "build-iso: no ISO was produced." >&2; exit 1; }
info() { echo "build-iso: $*"; }

edition="${1:-}"
[[ "$edition" =~ ^(lite|full)$ ]] || die "usage: $0 <lite|full> [--work DIR] [--out DIR]"
shift
work="$REPO/build/work"
out="$REPO/build/out"
while [[ $# -gt 0 ]]; do
    case "$1" in
        --work) work="${2:?--work needs a directory}"; shift 2 ;;
        --out)  out="${2:?--out needs a directory}"; shift 2 ;;
        *) die "unknown option: $1" ;;
    esac
done

# ------------------------------------------------------------ requirements ---
[[ "$(uname -m)" == "x86_64" ]] || die "x86_64 host required (found $(uname -m))"
[[ -f /etc/arch-release ]] || die "this must run on Arch Linux or an Arch-based distribution (/etc/arch-release not found). Use a container: see docs/building.md"
[[ $EUID -eq 0 ]] || die "root is required (mkarchiso mounts loop devices). Run with sudo."
for tool in mkarchiso pacman pacman-key mksquashfs xorriso; do
    command -v "$tool" > /dev/null 2>&1 || die "missing tool: $tool (run scripts/install-dependencies.sh)"
done
pacman-key --list-keys "$CACHYOS_KEY" > /dev/null 2>&1 \
    || die "CachyOS signing key $CACHYOS_KEY is not in the pacman keyring (run scripts/install-dependencies.sh)"

mkdir -p "$work" "$out"
free_kb="$(df --output=avail -k "$work" | tail -n1 | tr -d ' ')"
(( free_kb / 1024 / 1024 >= MIN_FREE_GB )) || die "less than ${MIN_FREE_GB} GB free in $work"

# ----------------------------------------------------------------- compose ---
profile="$work/profile-$edition"
info "composing $edition profile"
"$REPO/iso/build/compose-profile.sh" "$edition" "$profile"

# ------------------------------------------------------------------- build ---
info "running mkarchiso (this takes a long time and downloads packages)"
rm -rf "$work/mkarchiso-$edition"
mkarchiso -v -w "$work/mkarchiso-$edition" -o "$out" "$profile"

iso="$(find "$out" -maxdepth 1 -name "axiom-${edition}-*.iso" -printf '%T@ %p\n' | sort -n | tail -n1 | cut -d' ' -f2-)"
[[ -n "$iso" && -s "$iso" ]] || die "mkarchiso finished but no axiom-${edition}-*.iso was found in $out"

( cd "$out" && sha256sum "$(basename "$iso")" > "$(basename "$iso").sha256" )
info "built $iso"
"$REPO/scripts/validate-iso.sh" "$iso"
info "done. Boot-test it with scripts/test-iso-qemu.sh before installing on real hardware."
