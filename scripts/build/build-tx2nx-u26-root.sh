#!/usr/bin/env bash
# Build Ubuntu 26.04.1 into /u26 on the TX2 NX's NVMe root (nvme0n1p1, Ubuntu 18.04 stays as is).
# Run as root on the TX2 NX booted with our 5.10 kernel (RCM). Writes only /u26 and /root/u26-build.
# Usage: sudo bash build-tx2nx-u26-root.sh [--resume] INPUTS_DIR   (INPUTS_DIR: base tarball + modules tarball)
#   --resume: /u26 already has the packages (stage 1); redo from the modules on.
set -euo pipefail
KERNEL=5.10.216-tx2nx-t4
BASE=ubuntu-base-26.04.1-base-arm64.tar.gz
BASE_SHA=5a1906794ced63a71a8119c3f211ef5f0bbe0a243001b4bbd41fdf80c5b219fd   # Ubuntu's signed SHA256SUMS
MODS=modules-$KERNEL.tar.gz
TARGET=/u26
PACKAGES=(systemd systemd-sysv systemd-resolved systemd-timesyncd udev dbus libpam-systemd
    libnss-systemd openssh-server iproute2 iputils-ping ca-certificates sudo nano less kmod procps
    locales tzdata python3 zstd e2fsprogs usbutils pciutils file)
die() { echo "U26_ROOT=FAIL: $*" >&2; exit 1; }
trap 'rc=$?; [ $rc -eq 0 ] || echo "U26_ROOT=FAIL exit=$rc line=$LINENO"' EXIT
resume=0; if [[ ${1:-} == --resume ]]; then resume=1; shift; fi
[[ $EUID == 0 && $(uname -m) == aarch64 ]] || die "run as root on the TX2 NX"
[[ $(uname -r) == "$KERNEL" ]] || die "running $(uname -r), expected $KERNEL"
[[ $(findmnt -n -o SOURCE /) == /dev/nvme0n1p1 ]] || die "root is not nvme0n1p1"
in=$(realpath -e "$1")
echo "$BASE_SHA  $in/$BASE" | sha256sum -c --quiet - || die "base tarball does not match"
[[ -f $in/$MODS && -f $in/$MODS.sha256 ]] || die "no modules tarball"
(cd "$in" && sha256sum -c --quiet "$MODS.sha256") || die "modules tarball does not match"
if ((resume)); then [[ -x $TARGET/usr/sbin/sshd ]] || die "nothing to resume in $TARGET"
elif [[ -e $TARGET ]]; then [[ -z $(ls -A "$TARGET") ]] || die "$TARGET is not empty"; fi
timedatectl status | grep -q 'synchronized: yes' || die "clock not synchronized"

stamp=$(date -u +%Y%m%dT%H%M%SZ); rec=/root/u26-build/$stamp; mkdir -p "$rec"
exec > >(tee "$rec/build.log") 2>&1
echo "start $stamp $(uname -a)"
install -d -m 0755 "$TARGET"
((resume)) || tar -xzf "$in/$BASE" -C "$TARGET" --numeric-owner
mounts=()
cleanup() { for ((i=${#mounts[@]}-1;i>=0;i--)); do umount -l "${mounts[i]}" || true; done; }
trap 'rc=$?; cleanup; [ $rc -eq 0 ] || echo "U26_ROOT=FAIL exit=$rc"' EXIT
for d in proc sys dev dev/pts; do mount --bind /$d "$TARGET/$d"; mounts+=("$TARGET/$d"); done
cp /etc/resolv.conf "$TARGET/etc/resolv.conf"
ch() { chroot "$TARGET" env DEBIAN_FRONTEND=noninteractive LC_ALL=C "$@"; }
if ((resume == 0)); then
ch apt-get update
ch apt-get -y --no-install-recommends install "${PACKAGES[@]}"
ch apt-get -y --no-install-recommends full-upgrade
ch apt-get clean
fi

# 5.10 modules
# the tarball has lib/modules/...; keep the merged-/usr symlink lib -> usr/lib
rm -rf "$TARGET/usr/lib/modules/$KERNEL"
tar -xzf "$in/$MODS" -C "$TARGET" --numeric-owner --keep-directory-symlink
[[ -L $TARGET/lib && -d $TARGET/usr/lib/modules/$KERNEL ]] || die "modules did not land in usr/lib/modules"
ch depmod -a "$KERNEL"

# account: copy the module owner's existing account (uid 1000) with its password hash, SSH keys and sudo rule
user=$(getent passwd 1000 | cut -d: -f1); [[ $user == nvidia ]] || die "unexpected uid 1000: $user"
getent -s files passwd 1000 >/dev/null 2>&1 || true
chroot "$TARGET" getent passwd "$user" >/dev/null || {
ch groupadd -g 1000 "$user"
ch useradd -u 1000 -g 1000 -G adm,sudo,audio,video,dialout -m -s /bin/bash "$user"; }
hash=$(getent shadow "$user" | cut -d: -f2)
ch usermod -p "$hash" "$user"
install -d -m 0700 -o 1000 -g 1000 "$TARGET/home/$user/.ssh"
install -m 0600 -o 1000 -g 1000 "/home/$user/.ssh/authorized_keys" "$TARGET/home/$user/.ssh/authorized_keys"
install -m 0440 /etc/sudoers.d/90-nvidia-nopasswd "$TARGET/etc/sudoers.d/90-nvidia-nopasswd"

# system
echo tx2nx-u26 > "$TARGET/etc/hostname"
printf '127.0.0.1 localhost\n127.0.1.1 tx2nx-u26\n::1 localhost ip6-localhost ip6-loopback\n' > "$TARGET/etc/hosts"
printf '# root: nvme0n1p1:/u26, bound by the initrd (u26dir=/u26)\n' > "$TARGET/etc/fstab"
TZ_NAME=${TZ_NAME:-Etc/UTC}
ln -sf /usr/share/zoneinfo/$TZ_NAME "$TARGET/etc/localtime"; echo $TZ_NAME > "$TARGET/etc/timezone"
ch locale-gen en_US.UTF-8 ru_RU.UTF-8 >/dev/null; echo 'LANG=en_US.UTF-8' > "$TARGET/etc/default/locale"
cat > "$TARGET/etc/systemd/network/20-wired.network" <<NET
[Match]
Type=ether
Name=eth* en*

[Network]
DHCP=yes
NET
# fixed MAC: CBoot passes the module's MAC in /chosen/nvidia,ether-mac; mainline dwc-qos ignores it
cat > "$TARGET/usr/local/sbin/tx2nx-ether-mac" <<'MAC'
#!/bin/sh
f=/proc/device-tree/chosen/nvidia,ether-mac
[ -r "$f" ] || exit 0
mac=$(tr -d '\0' < "$f")
ip link set dev "$1" address "$mac"
MAC
chmod 0755 "$TARGET/usr/local/sbin/tx2nx-ether-mac"
echo 'ACTION=="add", SUBSYSTEM=="net", DRIVERS=="dwc-eth-dwmac", RUN+="/usr/local/sbin/tx2nx-ether-mac $name"' \
    > "$TARGET/etc/udev/rules.d/70-tx2nx-ether-mac.rules"
ch systemctl enable systemd-networkd systemd-resolved systemd-timesyncd ssh serial-getty@ttyS2.service
ln -sf ../run/systemd/resolve/stub-resolv.conf "$TARGET/etc/resolv.conf"
ssh-keygen -lf "$TARGET/etc/ssh/ssh_host_ed25519_key.pub" | tee "$rec/ssh-host-ed25519.txt"
cat "$TARGET/etc/os-release" | head -3
du -sh "$TARGET"
echo "U26_ROOT=OK record=$rec"
