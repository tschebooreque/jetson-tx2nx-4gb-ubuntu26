#!/bin/bash
# TX2 NX, root. remove stock 18.04 from eMMC (copy is on NVMe:
# /emmc-18.04-backup-20261216, 169785 entries, cp rc 0). Step 1 (reversible): move the 18.04 top-level
# entries of mmcblk0p1 into /old-18.04-20261216 (same filesystem, instant). Keeps /boot, /u26, lost+found.
# Undo: mv /mnt/app/old-18.04-20261216/* /mnt/app/old-18.04-20261216/.[!.]* /mnt/app/ 2>/dev/null
set -e
mkdir -p /mnt/app; mountpoint -q /mnt/app || mount /dev/mmcblk0p1 /mnt/app
cd /mnt/app
O=old-18.04-20261216
mkdir -p $O
for e in $(ls -A); do
  case "$e" in boot|u26|lost+found|$O) ;; *) mv -- "$e" $O/ ;; esac
done
ls -A /mnt/app; echo "stashed: $(ls -A $O | tr '\n' ' ')"
cd /; umount /mnt/app
