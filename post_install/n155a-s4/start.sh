#!/bin/bash
# 2026-12-16. Opt-in N155A S4 bootstrap for launchd.
set -eu
export PATH=/usr/bin:/bin:/usr/sbin:/sbin

sysctl -n kern.bootargs | grep -qw n155as4=1 || exit 0
cd /Library/PrivilegedHelperTools/local.n155a.s4
# The stock phxwaked reads this optional boot selection file. Do not arm
# BootNext or change a user's existing boot menu configuration.
test ! -e /usr/local/etc/phxwake-resume
test -x ./phxwaked && test -x ./phxwake.sh && test -x ./lid || exit 1

ready() {
    [ "$(sysctl -n debug.phxsleep_installed 2>/dev/null)" = 1 ] &&
    [ "$(sysctl -n debug.phxsleep_allow_s3 2>/dev/null)" = 0 ] &&
    sysctl -n debug.phxfb_wake >/dev/null 2>&1 &&
    sysctl -n debug.nvaccel_surface_gpu_on >/dev/null 2>&1
}

# The framebuffer can register before NMXAccel publishes the wait switch.
for ((i=0; i<60; i++)); do
    ready && break
    sleep 1
done
ready || exit 1
sysctl -w debug.nvaccel_surface_gpu_on=0
if ! launchctl print system/local.phxwake >/dev/null 2>&1; then
    launchctl bootstrap system "$PWD/local.phxwake.plist"
fi
sleep 2
launchctl print system/local.phxwake | grep -q 'state = running' || exit 1

# Leave the operator's saved power profiles alone. Check the selected profile.
pmset -g | grep -Eq '^[[:space:]]*hibernatemode[[:space:]]+25$' || exit 1
for ((i=0; i<180; i++)); do
    if test ! -e /var/db/phxboot.pending &&
       test ! -e /Users/Shared/gpu/phxboot-off &&
       nvram phxfb-boot 2>/dev/null | grep -Eq 'phxfb-boot[[:space:]]+1' &&
       tail -1 /var/log/phxboot.log | grep -q '^done ' &&
       [ "$(sysctl -n debug.nvaccel_iop_ok)" -gt 0 ]; then
        sysctl -w debug.nvaccel_surface_gpu_on=0
        if ! launchctl print system/local.n155a.lid >/dev/null 2>&1; then
            launchctl bootstrap system "$PWD/local.n155a.lid.plist"
        fi
        exit 0
    fi
    sleep 2
done
echo 'GPU readiness timeout: leaving lid monitor off' >&2
exit 1
