#!/bin/bash
# TX2 NX, root. Kernel k13 (#14: arm64 SError hooks + Tegra186 MCA handlers) with DT sram fix
# (SYSRAM limited to the BPMP IPC window 0x3004e000-0x3004ffff, trials/serr/NOTES.md).
# step "oneshot": copy Image + DTB, add LABEL u26k13 (= u26k12 with the k13 Image and the -serr-sram DTB),
#   DEFAULT u26k13 for ONE boot: tx2nx-oneshot-revert.service puts DEFAULT u26k12 back early in that boot,
#   so a later crash/reboot lands in the old kernel.
# step "confirm": DEFAULT u26k13 for good, guard service removed. Rollback: DEFAULT u26k12
#   (or extlinux.conf.before-k13).
set -e
STEP=$1; IMG=${2:-/tmp/Image-5.10-tx2nx-k13}; DTB=${3:-/tmp/tx2nx-u26-emmc-hdr40-p1-serr-sram.dtb}
mkdir -p /mnt/app; mountpoint -q /mnt/app || mount /dev/mmcblk0p1 /mnt/app
E=/mnt/app/boot/extlinux/extlinux.conf
setdef() { sed -i "s/^DEFAULT .*/DEFAULT $1/" $E; sync; }
case $STEP in
oneshot)
  cp -n $IMG /mnt/app/boot/Image-5.10-tx2nx-k13
  cp -n $DTB /mnt/app/boot/dtb/tx2nx-u26-emmc-hdr40-p1-serr-sram.dtb
  [ -e $E.before-k13 ] || cp -a $E $E.before-k13
  if ! grep -q "^LABEL u26k13" $E; then
  python3 - "$E" <<"P"
import sys,re
p=sys.argv[1]; s=open(p).read()
m=re.search(r"(LABEL u26k12\n(?:[ \t]+.*\n)+)", s); b=m.group(1)
q=b.replace("LABEL u26k12","LABEL u26k13").replace("Image-5.10-tx2nx-k12","Image-5.10-tx2nx-k13")
q=q.replace("tx2nx-u26-emmc-hdr40-p1.dtb","tx2nx-u26-emmc-hdr40-p1-serr-sram.dtb")
q=re.sub(r"\(5\.10 #13 k12: Denver/MCE idle fix", "(5.10 #14 k13: SYSRAM fix, MCA log, Denver/MCE idle fix", q, count=1)
assert "k13" in q and "serr-sram" in q and q!=b
s=s.replace(b, q+"\n"+b, 1); open(p,"w").write(s)
P
  fi
  cat > /usr/local/sbin/tx2nx-oneshot-revert <<"R"
#!/bin/sh
mkdir -p /mnt/app; mountpoint -q /mnt/app || mount /dev/mmcblk0p1 /mnt/app
sed -i "s/^DEFAULT .*/DEFAULT u26k12/" /mnt/app/boot/extlinux/extlinux.conf; sync
umount /mnt/app
R
  chmod +x /usr/local/sbin/tx2nx-oneshot-revert
  printf "[Unit]\nDescription=TX2 NX one-shot boot test: put extlinux DEFAULT u26k12 back\nDefaultDependencies=no\nAfter=local-fs.target\n[Service]\nType=oneshot\nExecStart=/usr/local/sbin/tx2nx-oneshot-revert\n[Install]\nWantedBy=sysinit.target\n" > /etc/systemd/system/tx2nx-oneshot-revert.service
  systemctl daemon-reload; systemctl enable tx2nx-oneshot-revert.service
  setdef u26k13 ;;
confirm)
  systemctl disable tx2nx-oneshot-revert.service || true
  rm -f /etc/systemd/system/tx2nx-oneshot-revert.service /usr/local/sbin/tx2nx-oneshot-revert; systemctl daemon-reload
  setdef u26k13 ;;
*) echo "usage: $0 oneshot|confirm [IMAGE] [DTB]"; exit 1 ;;
esac
grep -n -E "^DEFAULT|^LABEL|^ +LINUX|^ +FDT" $E
umount /mnt/app
