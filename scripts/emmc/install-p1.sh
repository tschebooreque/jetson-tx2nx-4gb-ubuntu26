#!/bin/bash
# TX2 NX, root. Adds LABEL u26p1 = Image #11 + DTB p1 (a3 + pinmux node with stock hdr40 state: I2S1, SPI1, SPI2, UARTC RTS/CTS, MCLK; GPC DMA; SPI1/SPI2 + spidev) as DEFAULT.
# Tested by kexec from u26a3 (2026-12-16): pins muxed as hdr40, /dev/spidev0.0-1.1 write OK (16 B and 4 KiB), audio cards 2.
set -e
cd /tmp/p1
sha256sum -c SHA256SUMS
mkdir -p /mnt/app; mountpoint -q /mnt/app || mount /dev/mmcblk0p1 /mnt/app
E=/mnt/app/boot/extlinux/extlinux.conf
cp -a $E $E.before-p1
(cd /mnt/app/boot && install -m 644 /tmp/p1/tx2nx-u26-emmc-hdr40-p1.dtb dtb/ && sha256sum Image-5.10-tx2nx-k11 dtb/tx2nx-u26-emmc-hdr40-p1.dtb)
if ! grep -q "^LABEL u26p1" $E; then
  APPEND=$(awk '/^LABEL u26a3/{f=1} f&&/APPEND/{sub(/^[ \t]*APPEND /,""); print; exit}' $E)
  INITRD=$(awk '/^LABEL u26a3/{f=1} f&&/INITRD/{print $2; exit}' $E)
  [ -n "$APPEND" ] && [ -n "$INITRD" ]
  cat >> $E <<X

LABEL u26p1
    MENU LABEL Ubuntu 26.04 (5.10 #11, DT p1: 40-pin I2S/SPI, audio, eMMC 196 MHz, cpufreq, HDMI, fan)
    LINUX /boot/Image-5.10-tx2nx-k11
    INITRD $INITRD
    FDT /boot/dtb/tx2nx-u26-emmc-hdr40-p1.dtb
    APPEND $APPEND
X
fi
sed -i "s/^DEFAULT u26a3$/DEFAULT u26p1/" $E
grep -n "^DEFAULT\|^LABEL" $E
awk '/^LABEL u26p1/{f=1} f' $E
echo spidev > /etc/modules-load.d/spidev.conf
umount /mnt/app
echo P1_INSTALL=OK
