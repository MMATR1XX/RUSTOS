#!/usr/bin/env bash
# Verify that every package named in Axiom's package lists and Hub catalogue exists in the
# repositories configured on THIS (Arch / CachyOS) machine. Run after `pacman -Sy`.
#
#   scripts/check-packages.sh
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
command -v pacman > /dev/null || { echo "check-packages: needs pacman (Arch-based host)" >&2; exit 3; }

mapfile -t pkgs < <(
    {
        cat "$REPO"/editions/*/packages/*.txt
        python3 - "$REPO" << 'PY'
import sys
sys.path.insert(0, sys.argv[1] + "/applications/axiom-core")
from axiom_core import catalog
for _, e in catalog.all_entries():
    if e.source == "pacman":
        print(e.id)
PY
    } | sed -e 's/#.*$//' -e 's/[[:space:]]*$//' -e '/^$/d' | sort -u
)

missing=0
for p in "${pkgs[@]}"; do
    if ! pacman -Si -- "$p" > /dev/null 2>&1; then
        echo "MISSING  $p"
        missing=$((missing + 1))
    fi
done
echo "checked ${#pkgs[@]} packages, $missing missing"
(( missing == 0 ))
