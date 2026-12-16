#!/bin/bash
# Run on a TX2 NX (as user with sudo -n). Usage: run.sh OUTDIR   — read-only except a 512 MB temp file in $HOME, deleted.
D=${1:-/tmp/bench}; mkdir -p $D; cd "$(dirname "$0")"
exec > >(tee $D/result.txt) 2>&1
echo "== system"; uname -r; grep PRETTY /etc/os-release; nvpmodel -q 2>/dev/null | grep -i "power mode"; grep -o "isolcpus=[^ ]*" /proc/cmdline
cat /sys/devices/system/cpu/cpu*/cpufreq/scaling_max_freq 2>/dev/null | sort -u | tr '\n' ' '; echo
echo "== boot"; systemd-analyze 2>/dev/null | head -1; echo "mem_used_idle_MiB $(free -m | awk '/Mem:/{print $3}')"
temp(){ for z in /sys/class/thermal/thermal_zone*; do printf "%s=%s " $(cat $z/type) $(($(cat $z/temp)/1000)); done; echo; }
pw(){ for f in /sys/class/hwmon/hwmon*/; do [ "$(cat $f/name 2>/dev/null)" = ina3221 ] && for i in 1 2 3; do printf "%s=%smV*%smA " "$(cat $f/in${i}_label 2>/dev/null)" "$(cat $f/in${i}_input 2>/dev/null)" "$(cat $f/curr${i}_input 2>/dev/null)"; done; done
  for f in /sys/bus/i2c/drivers/ina3221x/*/iio:device*/; do [ -d $f ] && for i in 0 1 2; do printf "ch%s=%smW " $i "$(cat $f/in_power${i}_input 2>/dev/null)"; done; done; echo; }
echo "== idle"; sleep 20; echo "temp_idle $(temp)"; echo "power_idle $(pw)"
for r in 1 2 3; do echo "== cpu+mem run $r"; ./bench-static; done
echo "power_load $( (./bench-static >/dev/null &) ; sleep 8; pw)"; sleep 15; echo "temp_after_load $(temp)"
for r in 1 2 3; do echo "== openssl run $r"; openssl speed -seconds 3 -multi 6 sha256 2>/dev/null | tail -1; openssl speed -seconds 3 sha256 2>/dev/null | tail -1; done
head -c 200000000 /dev/urandom > /dev/shm/rnd; base64 /dev/shm/rnd | head -c 200000000 > /dev/shm/txt; rm /dev/shm/rnd
TIMEFORMAT=%R; for r in 1 2 3; do echo "gzip_200MB_s $( { time gzip -6 -c /dev/shm/txt > /dev/null; } 2>&1 )"; done
rm -f /dev/shm/txt
echo "== disk (root fs: $(findmnt -no SOURCE /))"; sync
for r in 1 2 3; do dd if=/dev/zero of=$HOME/.bench.tmp bs=4M count=128 oflag=direct conv=fsync 2>&1 | tail -1; dd if=$HOME/.bench.tmp of=/dev/null bs=4M iflag=direct 2>&1 | tail -1; rm -f $HOME/.bench.tmp; done
if sudo -n true 2>/dev/null; then for r in 1 2 3; do sudo -n dd if=/dev/mmcblk0 of=/dev/null bs=4M count=256 iflag=direct skip=$((r*300)) 2>&1 | tail -1; done; fi
echo "== gpu"; [ -x ./gpubench ] && for r in 1 2 3; do ./gpubench; done
echo DONE
