#!/bin/bash
# Stage A: put Ubuntu 26.04 (/u26 from NVMe) + kernel 5.10 files into eMMC APP (mmcblk0p1) as FILES,
# add extlinux label "u26". DEFAULT is NOT changed. No raw writes to any partition.
# Run as root on stock 4.9/18.04 (root on NVMe). Usage: emmc-stage-a.sh INPUTS_DIR
set -euo pipefail
in=${1:?inputs dir}
stamp=$(date -u +%Y%m%dT%H%M%SZ)
log=/root/emmc-$stamp; mkdir -p "$log"
exec > >(tee "$log/stage-a.log") 2>&1
trap 'rc=$?; [ $rc -eq 0 ] || echo "EMMC_STAGE_A=FAIL exit=$rc line=$LINENO"' EXIT
APP=/dev/mmcblk0p1; M=/mnt/emmc-app
[[ $(uname -r) == 4.9* ]] || { echo "not on stock 4.9"; exit 1; }
[[ $(findmnt -no SOURCE /) != "$APP" ]] || { echo "APP is the running root"; exit 1; }
[[ -x /u26/usr/sbin/sshd ]] || { echo "no /u26 on this root"; exit 1; }
(cd "$in" && sha256sum -c SHA256SUMS)

sums() { for p in /dev/mmcblk0boot0 /dev/mmcblk0boot1 $(ls /dev/mmcblk0p* | grep -v 'mmcblk0p1$' | sort -V); do
  printf '%s %s\n' "$(dd if=$p bs=1M status=none | sha256sum | cut -d' ' -f1)" "$p"; done; }
sums > "$log/parts-before.txt"; wc -l < "$log/parts-before.txt"

mkdir -p $M
findmnt $M >/dev/null || mount $APP $M
B=$M/boot
[[ -f $B/extlinux/extlinux.conf.stock-20261213 ]] || cp -a $B/extlinux/extlinux.conf $B/extlinux/extlinux.conf.stock-20261213
cp -a $B/extlinux/extlinux.conf "$log/extlinux.conf.before"
df -h $M

rsync -aHAXx --numeric-ids --delete /u26/ $M/u26/
# UARTC getty back on the 8250 port (ttyTHS2 experiment is not used here)
rm -f $M/u26/etc/systemd/system/getty.target.wants/serial-getty@ttyTHS2.service
ln -sf /usr/lib/systemd/system/serial-getty@.service $M/u26/etc/systemd/system/getty.target.wants/serial-getty@ttyS2.service
[[ -x $M/u26/usr/sbin/sshd && -L $M/u26/lib ]]

install -m 0644 "$in/Image-5.10-tx2nx" $B/Image-5.10-tx2nx
mkdir -p $B/dtb
install -m 0644 "$in/tx2nx-u26-emmc.dtb" $B/dtb/tx2nx-u26-emmc.dtb
install -m 0644 "$in/initrd-tx2nx-u26" $B/initrd-tx2nx-u26
(cd $B && sha256sum -c <(sed 's#  tx2nx-u26-emmc.dtb#  dtb/tx2nx-u26-emmc.dtb#' "$in/SHA256SUMS"))

if ! grep -q '^LABEL u26' $B/extlinux/extlinux.conf; then
cat >> $B/extlinux/extlinux.conf <<'EOF'

# Ubuntu 26.04 + kernel 5.10 (tx2nx-u26). Root: eMMC APP, directory /u26. PCIe disabled in DTB.
LABEL u26
    MENU LABEL Ubuntu 26.04 (5.10, eMMC /u26)
    LINUX /boot/Image-5.10-tx2nx
    INITRD /boot/initrd-tx2nx-u26
    FDT /boot/dtb/tx2nx-u26-emmc.dtb
    APPEND ${cbootargs} root=/dev/mmcblk0p1 rw rootwait rootfstype=ext4 u26dir=/u26 earlycon=uart8250,mmio32,0x0c280000 console=ttyS2,115200n8 keep_bootcon net.ifnames=0 systemd.show_status=0 systemd.log_target=kmsg softlockup_panic=0 hung_task_panic=0 panic=10
EOF
fi
cp -a $B/extlinux/extlinux.conf "$log/extlinux.conf.after"
diff "$log/extlinux.conf.before" "$log/extlinux.conf.after" || true
grep -E '^(DEFAULT|TIMEOUT)' $B/extlinux/extlinux.conf
sync; umount $M
sums > "$log/parts-after.txt"
diff "$log/parts-before.txt" "$log/parts-after.txt" && echo "other partitions unchanged"
echo "log: $log"
echo EMMC_STAGE_A=OK
