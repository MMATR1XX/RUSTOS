#!/usr/bin/env bash
# Measure boot time, idle RAM/CPU, disk usage and app start time on the CURRENT machine.
#
#   scripts/benchmark.sh run [--idle-seconds 60] [--out reports/]
#   scripts/benchmark.sh compare lite.json full.json
#
# Reports are written to reports/ with the test conditions. Unmeasurable values are labelled
# "unavailable"; nothing is estimated.
set -euo pipefail
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
exec python3 "$REPO/tests/hardware/benchmark.py" "$@"
