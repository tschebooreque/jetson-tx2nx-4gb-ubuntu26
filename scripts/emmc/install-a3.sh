#!/bin/bash
# TX2 NX, root. Adds LABEL u26a3 = Image #11 + DTB a3 (e1 + APE audio graph from mainline v6.12, ADMA reg fix, DUMMY DAI links) as DEFAULT.
# Tested by kexec from u26e1 (2026-12-16): card APE registered, I2S1 playback and DMIC1 capture run.
set -e
cd /tmp/a3
sha256sum -c SHA256SUMS
mkdir -p /mnt/app; mountpoint -q /mnt/app || mount /dev/mmcblk0p1 /mnt/app
E=/mnt/app/boot/extlinux/extlinux.conf
cp -a $E $E.before-a3
(cd /mnt/app/boot && install -m 644 /tmp/a3/tx2nx-u26-emmc-audio-a3.dtb dtb/ && sha256sum Image-5.10-tx2nx-k11 dtb/tx2nx-u26-emmc-audio-a3.dtb)
if ! grep -q "^LABEL u26a3" $E; then
  APPEND=$(awk '/^LABEL u26e1/{f=1} f&&/APPEND/{sub(/^[ \t]*APPEND /,""); print; exit}' $E)
  INITRD=$(awk '/^LABEL u26e1/{f=1} f&&/INITRD/{print $2; exit}' $E)
  [ -n "$APPEND" ] && [ -n "$INITRD" ]
  cat >> $E <<X

LABEL u26a3
    MENU LABEL Ubuntu 26.04 (5.10 #11, DT a3: APE audio, eMMC 196 MHz, cpufreq, HDMI, fan)
    LINUX /boot/Image-5.10-tx2nx-k11
    INITRD $INITRD
    FDT /boot/dtb/tx2nx-u26-emmc-audio-a3.dtb
    APPEND $APPEND
X
fi
sed -i "s/^DEFAULT u26e1$/DEFAULT u26a3/" $E
grep -n "^DEFAULT\|^LABEL" $E
awk '/^LABEL u26a3/{f=1} f' $E
umount /mnt/app
echo A3_INSTALL=OK
