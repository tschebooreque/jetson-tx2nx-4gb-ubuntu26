#!/bin/bash
# TX2 NX, root. Step 2 (final), after a good boot of u26e1 with 18.04 stashed:
# delete /old-18.04-20261216 on mmcblk0p1 (copy on NVMe /emmc-18.04-backup-20261216), and trim extlinux:
# drop LABEL primary (eMMC 18.04) and old trial labels; keep u26e1 (DEFAULT), u26c11, u26f1, nvme.
set -e
mkdir -p /mnt/app; mountpoint -q /mnt/app || mount /dev/mmcblk0p1 /mnt/app
test -d /mnt/app/u26/usr && test -f /mnt/app/boot/Image-5.10-tx2nx-k11
df -h /mnt/app | tail -1
rm -rf --one-file-system /mnt/app/old-18.04-20261216
E=/mnt/app/boot/extlinux/extlinux.conf
cp -a $E $E.before-rm1804
python3 - $E <<'P'
import sys, re
p = sys.argv[1]; s = open(p).read()
KEEP = {'u26e1', 'u26c11', 'u26f1', 'nvme'}
parts = re.split(r'(?m)^(?=LABEL )', s)
head, labels = parts[0], parts[1:]
kept = [b for b in labels if b.split()[1] in KEEP]
open(p, 'w').write(head + ''.join(kept))
print('kept', [b.split()[1] for b in kept], 'dropped', [b.split()[1] for b in labels if b.split()[1] not in KEEP])
P
grep -n "^DEFAULT\|^LABEL\|^TIMEOUT\|MENU TITLE" $E
grep -q "^DEFAULT u26e1" $E
sync; df -h /mnt/app | tail -1
cd /; umount /mnt/app
echo RM1804=OK
