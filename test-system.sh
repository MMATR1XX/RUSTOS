#!/usr/bin/env bash
# Runtime self-test for an INSTALLED (or live) Axiom OS system. Run it on the machine itself.
#
#   scripts/test-system.sh
#
# Every check prints PASS/FAIL/SKIP; exit status is non-zero if any check fails.
set -uo pipefail

fail=0
pass() { echo "PASS  $1"; }
bad()  { echo "FAIL  $1"; fail=1; }
skip() { echo "SKIP  $1"; }
check() { local d="$1"; shift; if "$@" > /dev/null 2>&1; then pass "$d"; else bad "$d"; fi; }

# shellcheck disable=SC1091
source /etc/os-release 2> /dev/null || true
check "os-release identifies Axiom"              test "${ID:-}" = "axiom"
check "edition marker present (lite|full)"       grep -Eq '^(lite|full)$' /etc/axiom-edition
check "privileged helper installed, root-owned"  test "$(stat -c '%U:%a' /usr/lib/axiom/axiom-helper)" = "root:755"
check "polkit policy installed"                  test -f /usr/share/polkit-1/actions/org.axiom.helper.policy
check "helper refuses unknown actions"           bash -c 'test -x /usr/lib/axiom/axiom-helper && ! /usr/lib/axiom/axiom-helper bogus-action'
for svc in NetworkManager lightdm ufw power-profiles-daemon bluetooth; do
    check "service enabled: $svc"                systemctl is-enabled --quiet "$svc.service"
done
check "default target is graphical"              test "$(systemctl get-default)" = "graphical.target"
check "no failed systemd units"                  test "$(systemctl --failed --no-legend | wc -l)" -eq 0
if [[ -e /sys/block/zram0 ]]; then pass "zram device exists"; else bad "zram device exists"; fi
check "Plymouth theme installed"                 test -f /usr/share/plymouth/themes/axiom/axiom.plymouth
check "wallpapers installed (4 themes)"          test "$(find /usr/share/backgrounds/axiom -name '*.svg' | wc -l)" -ge 4
for b in axiom-hub axiom-settings axiom-gaming axiom-welcome axiom-launcher axiom-quick-settings axiom-ctl; do
    check "launcher on PATH: $b"                 command -v "$b"
done
check "Python modules import"                    python3 -c "import sys; sys.path.insert(0,'/usr/lib/axiom/python'); import axiom_core.cli, axiom_core.packages, axiom_core.perf"
if python3 -c "import gi; gi.require_version('Gtk','3.0')" 2> /dev/null; then
    check "GUI modules import (GTK)"             python3 -c "import sys; sys.path.insert(0,'/usr/lib/axiom/python'); import axiom_hub.app, axiom_settings.pages, axiom_gaming.app, axiom_launcher.app, axiom_quicksettings.app, axiom_welcome.app"
else
    skip "GTK/PyGObject not available"
fi
check "axiom-ctl hwcheck runs"                   axiom-ctl hwcheck
check "pacman signature checking is required"    grep -Eq '^SigLevel\s*=\s*Required' /etc/pacman.conf
check "firewall configured (ufw installed)"      command -v ufw
exit "$fail"
