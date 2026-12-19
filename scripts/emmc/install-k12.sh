#!/bin/bash
# TX2 NX, root. Kernel k12 (#13: MCE cluster C-state CC1 + Denver EDVD restore, trials/cstate/NOTES.md).
# step "oneshot": copy the Image, add LABEL u26k12 (= u26q1 with the k12 Image), DEFAULT u26k12 for ONE boot:
#   tx2nx-oneshot-revert.service puts DEFAULT u26q1 back early in that boot, so a later crash/reboot
#   lands in the old kernel.
# step "confirm": DEFAULT u26k12 for good, guard service removed, Denver back to 2035 MHz in MAXN
#   (nvpmodel conf from .before-denvercap). Rollback: DEFAULT u26q1 + extlinux.conf.before-k12.
set -e
STEP=$1; IMG=${2:-/tmp/Image-5.10-tx2nx-k12}
mkdir -p /mnt/app; mountpoint -q /mnt/app || mount /dev/mmcblk0p1 /mnt/app
E=/mnt/app/boot/extlinux/extlinux.conf
setdef() { sed -i "s/^DEFAULT .*/DEFAULT $1/" $E; sync; }
case $STEP in
oneshot)
  cp -n $IMG /mnt/app/boot/Image-5.10-tx2nx-k12
  [ -e $E.before-k12 ] || cp -a $E $E.before-k12
  if ! grep -q "^LABEL u26k12" $E; then
  python3 - "$E" <<"P"
import sys,re
p=sys.argv[1]; s=open(p).read()
m=re.search(r"(LABEL u26q1\n(?:[ \t]+.*\n)+)", s); b=m.group(1)
q=b.replace("LABEL u26q1","LABEL u26k12").replace("Image-5.10-tx2nx-k11","Image-5.10-tx2nx-k12")
q=re.sub(r"\(5\.10 #11", "(5.10 #13 k12: Denver/MCE idle fix", q, count=1)
assert "k12" in q and q!=b
s=s.replace(b, q+"\n"+b, 1); open(p,"w").write(s)
P
  fi
  cat > /usr/local/sbin/tx2nx-oneshot-revert <<"R"
#!/bin/sh
mkdir -p /mnt/app; mountpoint -q /mnt/app || mount /dev/mmcblk0p1 /mnt/app
sed -i "s/^DEFAULT .*/DEFAULT u26q1/" /mnt/app/boot/extlinux/extlinux.conf; sync
umount /mnt/app
R
  chmod +x /usr/local/sbin/tx2nx-oneshot-revert
  printf "[Unit]\nDescription=TX2 NX one-shot boot test: put extlinux DEFAULT u26q1 back\nDefaultDependencies=no\nAfter=local-fs.target\n[Service]\nType=oneshot\nExecStart=/usr/local/sbin/tx2nx-oneshot-revert\n[Install]\nWantedBy=sysinit.target\n" > /etc/systemd/system/tx2nx-oneshot-revert.service
  systemctl daemon-reload; systemctl enable tx2nx-oneshot-revert.service
  setdef u26k12 ;;
confirm)
  systemctl disable tx2nx-oneshot-revert.service || true
  rm -f /etc/systemd/system/tx2nx-oneshot-revert.service /usr/local/sbin/tx2nx-oneshot-revert; systemctl daemon-reload
  setdef u26k12
  C=$(readlink -f /etc/nvpmodel.conf)
  [ -e $C.before-denvercap ] && cp -a $C.before-denvercap $C
  grep -n "^CPU_DENVER MAX_FREQ" $C | head -2
  nvpmodel -m 0 >/dev/null 2>&1 || true ;;
*) echo "usage: $0 oneshot|confirm [IMAGE]"; exit 1 ;;
esac
grep -n -E "^DEFAULT|^LABEL|^ +LINUX" $E
umount /mnt/app
