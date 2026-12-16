#!/bin/bash
# TX2 NX, root. Adds LABEL u26e1 = Image #11 + DTB e1 (f1 + mmc@3460000 max-clk-limit 196 MHz) as DEFAULT.
# Tested by kexec from u26c11 (2026-12-15): eMMC HS400 157 MHz (was 6.1 MHz), 223 MB/s read, no tuning errors.
set -e
cd /tmp/e1
sha256sum -c SHA256SUMS
mkdir -p /mnt/app; mountpoint -q /mnt/app || mount /dev/mmcblk0p1 /mnt/app
E=/mnt/app/boot/extlinux/extlinux.conf
cp -a $E $E.before-e1
(cd /mnt/app/boot && install -m 644 /tmp/e1/tx2nx-u26-emmc-emmcclk-e1.dtb dtb/ && sha256sum Image-5.10-tx2nx-k11 dtb/tx2nx-u26-emmc-emmcclk-e1.dtb)
if ! grep -q "^LABEL u26e1" $E; then
  APPEND=$(awk '/^LABEL u26c11/{f=1} f&&/APPEND/{sub(/^[ \t]*APPEND /,""); print; exit}' $E)
  INITRD=$(awk '/^LABEL u26c11/{f=1} f&&/INITRD/{print $2; exit}' $E)
  [ -n "$APPEND" ] && [ -n "$INITRD" ]
  cat >> $E <<X

LABEL u26e1
    MENU LABEL Ubuntu 26.04 (5.10 #11, DT e1: eMMC 196 MHz cap, cpufreq, HDMI, fan, /u26)
    LINUX /boot/Image-5.10-tx2nx-k11
    INITRD $INITRD
    FDT /boot/dtb/tx2nx-u26-emmc-emmcclk-e1.dtb
    APPEND $APPEND
X
fi
sed -i "s/^DEFAULT u26c11$/DEFAULT u26e1/" $E
grep -n "^DEFAULT\|^LABEL" $E
awk '/^LABEL u26e1/{f=1} f' $E
umount /mnt/app
echo E1_INSTALL=OK
