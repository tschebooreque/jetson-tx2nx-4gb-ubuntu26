#!/bin/bash
# 3 h CPU+GPU stress with a 10 s log. Usage: run3h.sh OUTDIR SECONDS GPUBENCH
D=$1; S=${2:-10800}; G=$3; mkdir -p $D; cd "$(dirname "$0")"
gf=$(ls /sys/class/devfreq/*gp*/cur_freq 2>/dev/null | head -1)
mon(){ while :; do printf "%s up=%s cpu=%s gpu=%s temp=" "$(date +%T)" "$(cut -d' ' -f1 /proc/uptime)" "$(cat /sys/devices/system/cpu/cpu*/cpufreq/scaling_cur_freq | sed 's/000$//' | tr '\n' ',')" "$(($(cat $gf)/1000000))"
  for z in /sys/class/thermal/thermal_zone*; do t=$(cat $z/temp 2>/dev/null) && printf "%s:%s," "$(cat $z/type)" "$((t/1000))"; done
  printf " pw="; for f in /sys/bus/i2c/drivers/ina3221x/*/iio:device*/; do [ -d $f ] && for i in 0 1 2; do printf "%s," "$(cat $f/in_power${i}_input 2>/dev/null)"; done; done
  for f in /sys/class/hwmon/hwmon*/; do [ "$(cat $f/name 2>/dev/null)" = ina3221 ] && for i in 1 2 3; do printf "%s," "$(( $(cat $f/in${i}_input 2>/dev/null || echo 0) * $(cat $f/curr${i}_input 2>/dev/null || echo 0) / 1000 ))"; done; done
  echo; sleep 10; done; }
mon > $D/mon.log 2>&1 & M=$!
./stress $S > $D/cpu.log 2>&1 & C=$!
( end=$((SECONDS+S)); while [ $SECONDS -lt $end ]; do echo "$(date +%T) $($G 2>&1 | grep -E 'd2d|fma|err' | tr '\n' ' ')"; done ) > $D/gpu.log 2>&1 & P=$!
wait $C; wait $P; kill $M; echo DONE $(date +%T) > $D/done
