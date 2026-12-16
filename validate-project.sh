#!/usr/bin/env bash
# Validate the Axiom OS source tree on any Linux machine (no Arch tools needed).
#
#   scripts/validate-project.sh [--strict]
#
# --strict turns "tool not installed" (shellcheck, pytest) into failures, as CI does.
set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO" || exit 1
strict=no
[[ "${1:-}" == "--strict" ]] && strict=yes
fail=0

ok()   { echo "PASS  $1"; }
no()   { echo "FAIL  $1"; fail=1; }
warn() { echo "SKIP  $1"; [[ "$strict" == yes ]] && fail=1; }

# 1. Required structure
required=(
    README.md LICENSE CONTRIBUTING.md SECURITY.md CHANGELOG.md .gitignore
    editions/common/packages/base.txt editions/lite/packages/desktop.txt editions/full/packages/desktop.txt
    iso/profiles/lite/profile.conf iso/profiles/full/profile.conf iso/build/compose-profile.sh
    iso/boot/grub/grub.cfg iso/boot/syslinux/syslinux.cfg
    installer/config/settings.conf installer/scripts/axiom-post-install.sh
    system/security/axiom-helper system/security/org.axiom.helper.policy
    scripts/build-iso.sh scripts/install-dependencies.sh scripts/validate-project.sh scripts/test-system.sh
    docs/architecture.md docs/installation.md docs/building.md docs/troubleshooting.md docs/gaming.md
    docs/performance.md docs/hardware-compatibility.md
    .github/workflows/ci.yml
)
missing=0
for f in "${required[@]}"; do [[ -e "$f" ]] || { echo "  missing: $f"; missing=1; }; done
if (( missing == 0 )); then ok "required files present"; else no "required files present"; fi

# 2. Shell scripts
mapfile -t shells < <(find scripts iso installer system -type f \( -name '*.sh' -o -name 'axiom-post-install.sh' \) | sort)
bad=0
for s in "${shells[@]}"; do bash -n "$s" || bad=1; done
if (( bad == 0 )); then ok "bash syntax (${#shells[@]} scripts)"; else no "bash syntax"; fi
if command -v shellcheck > /dev/null; then
    if shellcheck -x "${shells[@]}"; then ok "shellcheck"; else no "shellcheck"; fi
else
    warn "shellcheck not installed"
fi

# 3. Python
if python3 -m compileall -q applications system/security tests branding/tools > /dev/null; then ok "python compiles"; else no "python compiles"; fi
if python3 - << 'PY'

import pathlib, sys, xml.dom.minidom as m
bad = 0
for p in list(pathlib.Path(".").rglob("*.xml")) + list(pathlib.Path(".").rglob("*.svg")) + list(pathlib.Path(".").rglob("*.policy")):
    if "node_modules" in p.parts:
        continue
    try:
        m.parse(str(p))
    except Exception as e:
        print("  bad xml:", p, e); bad = 1
for p in pathlib.Path("desktop/applications").glob("*.desktop"):
    t = p.read_text()
    for key in ("Name=", "Exec=", "Type=Application"):
        if key not in t:
            print("  desktop file missing", key, p); bad = 1
sys.exit(bad)
PY
then ok "XML/desktop/policy files well-formed"; else no "XML/desktop/policy files well-formed"; fi

# 4. Test suite (unit + integration: composes both editions)
if python3 -m pytest --version > /dev/null 2>&1; then
    if python3 -m pytest -q tests; then ok "pytest"; else no "pytest"; fi
else
    warn "pytest not installed"
fi

# 5. Honesty checks: marketing claims that must not appear without measurements
if grep -RInE "([0-9]+ ?MB (idle|RAM at idle)|boots in [0-9]+ ?s|[0-9]+(\.[0-9]+)? ?x faster)" README.md docs 2> /dev/null | grep -v "docs/performance.md" ; then
    no "no unmeasured performance claims in README/docs"
else
    ok "no unmeasured performance claims in README/docs"
fi
exit "$fail"
