#!/bin/bash
# Build host: kexec a running TX2 NX (Ubuntu 26.04 on eMMC) into IMAGE + DTB from RAM, without touching the eMMC.
# If the new kernel panics, the watchdog (panic=10) reboots into the eMMC DEFAULT entry.
# Needs: passwordless SSH as a sudoer to $BOARD, kexec-tools on the board. Optional UART log: $UART_LOG (being written).
# Usage: BOARD=user@host kexec-test.sh IMAGE DTB [extra cmdline]
set -u
IMG=$1; DTB=$2; EXTRA=${3:-}; B=${BOARD:?set BOARD=user@host}
scp -q "$IMG" "$B:/tmp/kx-Image"; scp -q "$DTB" "$B:/tmp/kx.dtb"
ssh -o BatchMode=yes "$B" "set -e; sudo -n mkdir -p /mnt/app; mountpoint -q /mnt/app || sudo -n mount /dev/mmcblk0p1 /mnt/app
 cp /mnt/app/boot/initrd-tx2nx-u26 /tmp/kx-initrd; sudo -n umount /mnt/app
 sudo -n kexec -c -l /tmp/kx-Image --initrd=/tmp/kx-initrd --dtb=/tmp/kx.dtb --command-line=\"\$(cat /proc/cmdline) $EXTRA\"
 test \$(cat /sys/kernel/kexec_loaded) = 1; sudo -n systemd-run --on-active=2 systemctl kexec >/dev/null"
echo "kexec started $(date -u +%T)"
sleep 20
for i in $(seq 1 100); do
  [ -n "${UART_LOG:-}" ] && grep -a -q -E "Kernel panic|welcome to lk" "$UART_LOG" && break
  u=$(ssh -o BatchMode=yes -o ConnectTimeout=3 "$B" "cat /proc/uptime" 2>/dev/null)
  [ -n "$u" ] && [ "${u%%.*}" -lt 300 ] && [ "${u%%.*}" -gt 30 ] && break
  sleep 5
done
echo "uptime: ${u:-none}"
ssh -o BatchMode=yes "$B" "uname -v; grep -o 'kx.dtb' /proc/cmdline >/dev/null; sudo -n dmesg --level=err,crit | tail -5" 2>/dev/null
