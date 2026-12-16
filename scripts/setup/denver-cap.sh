#!/bin/bash
# TX2 NX, root: cap the Denver cluster (CPUs 1-2) in nvpmodel's MAXN mode.
# Ubuntu 26.04 kernel 5.10 (#11 cpufreq) panics with an asynchronous SError under sustained all-core CPU+GPU load
# when Denver runs at 2035.2 MHz (8 min to a few hours). 1420.8 MHz ran 2.5 h clean (16.12.2026); see known issues.
# Usage: denver-cap.sh [kHz]   default 1804800. Keeps a backup; applies now and on every boot (nvpmodel.service).
set -e
F=${1:-1804800}
C=$(readlink -f /etc/nvpmodel.conf)
grep -q "^CPU_DENVER MAX_FREQ" "$C" || { echo "no CPU_DENVER MAX_FREQ in $C"; exit 1; }
[ -e "$C.before-denvercap" ] || cp -a "$C" "$C.before-denvercap"
# only the MAXN block (ID=0): the first CPU_DENVER MAX_FREQ line after its header
awk -v f="$F" '/^< POWER_MODEL ID=0 /{m=1} m && /^CPU_DENVER MAX_FREQ/{print "CPU_DENVER MAX_FREQ " f; m=0; next} {print}' "$C.before-denvercap" > "$C.new"
diff "$C.before-denvercap" "$C.new" || true
mv "$C.new" "$C"
nvpmodel -m 0 >/dev/null 2>&1 || nvpmodel -f /etc/nvpmodel.conf -m 0
echo "Denver max now: $(cat /sys/devices/system/cpu/cpufreq/policy1/scaling_max_freq) kHz"
