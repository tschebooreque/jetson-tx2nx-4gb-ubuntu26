#!/bin/bash
# TX2 NX, root. Boot time: (1) LABEL u26q1 = u26p1 + "quiet" (kernel messages below warning no longer go to the
# 115200-baud UART synchronously: kernel 50 s -> 2.9 s, kexec-tested 16.12), DEFAULT u26q1;
# (2) tx2nx-eth0-retry.service Type=exec, so its 25 s wait no longer holds multi-user.target.
set -e
mkdir -p /mnt/app; mountpoint -q /mnt/app || mount /dev/mmcblk0p1 /mnt/app
E=/mnt/app/boot/extlinux/extlinux.conf
cp -a $E $E.before-q1
if ! grep -q "^LABEL u26q1" $E; then
python3 - "$E" <<'P'
import sys,re
p=sys.argv[1]; s=open(p).read()
m=re.search(r"(LABEL u26p1\n(?:[ \t]+.*\n)+)", s); b=m.group(1)
q=b.replace("LABEL u26p1","LABEL u26q1").replace("APPEND ","APPEND quiet ",1)
q=re.sub(r"(MENU LABEL[^\n]*)", r"\1 quiet", q, count=1)
s=s.replace(b, q+"\n"+b, 1)
s=re.sub(r"^DEFAULT .*$", "DEFAULT u26q1", s, flags=re.M)
open(p,"w").write(s)
P
fi
grep -n -E "^DEFAULT|^LABEL|APPEND quiet" $E
sync; umount /mnt/app
U=/etc/systemd/system/tx2nx-eth0-retry.service
cp -a $U /root/tx2nx-eth0-retry.service.before-q1
sed -i 's/^Type=oneshot/Type=exec/' $U; grep Type= $U; systemctl daemon-reload
