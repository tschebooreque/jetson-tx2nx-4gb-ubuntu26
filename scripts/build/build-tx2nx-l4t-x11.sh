#!/bin/bash
# Build host (x86_64 Ubuntu): build tx2nx-l4t-gl and tx2nx-l4t-x11 for the TX2 NX on Ubuntu 26.04 (GPU desktop).
# tx2nx-l4t-gl: NVIDIA's OpenGL/GLES/EGL/GLX/Vulkan libraries from nvidia-l4t-3d-core 35.6.5, unchanged.
# tx2nx-l4t-x11: Ubuntu 20.04's X server 1.20.13 (xserver-xorg-core 2:1.20.13-1ubuntu1~20.04.20 and
#   xserver-xorg-input-libinput 0.29.0-1, files from the JetPack 5.1.7 Xavier NX sample rootfs, which
#   has these exact versions) in /usr/lib/tx2nx-xorg, with NVIDIA's R35.6.5 X driver and GLX module.
#   NVIDIA's X driver needs X ABI 24 (1.20); 26.04's 1.21 cannot load it (same as the Nano project).
# No NVIDIA maintainer scripts. Same layout as the Nano's nano-l4t-gl / nano-l4t-x11 (R35 set).
set -euo pipefail
W=${W:-$HOME/tx2nx-u26};   # work dir: jp5/ (L4T R35.6.5 debs + SHA256SUMS.debs), x11-debs/ (output)
 J=$W/jp5; OUT=$W/x11-debs; V=35.6.5-20260701022834+u26.1; XV=35.6.5-20260701022834+u26.2  # x11 u26.2: ships 40-libinput.conf
RF=${RF:-$HOME/nvidia-sdkm/nvidia/nvidia_sdk/JetPack_5.1.7_Linux_JETSON_XAVIER_NX_TARGETS/Linux_for_Tegra/rootfs}
ST=$RF/var/lib/dpkg/status
ver() { awk -v p=$1 '$1=="Package:"{x=($2==p)} x&&$1=="Version:"{print $2;exit}' $ST; }
[ "$(ver xserver-xorg-core)" = "2:1.20.13-1ubuntu1~20.04.20" ]
[ "$(ver xserver-xorg-input-libinput)" = "0.29.0-1" ]
# rootfs files must match the packages' md5sums
# (the sample rootfs leaves out man pages, so only the files taken are checked)
(cd $RF && cat var/lib/dpkg/info/xserver-xorg-core.md5sums var/lib/dpkg/info/xserver-xorg-input-libinput.md5sums \
  | grep -E " usr/lib/xorg/(Xorg|modules/(libfb|libwfb|extensions/libglx|input/libinput_drv)\.so)$| usr/share/doc/xserver-xorg-(core|input-libinput)/copyright$" \
  | tee /dev/stderr | md5sum -c --quiet) 2>&1 | wc -l
(cd $J && sha256sum -c --quiet <(grep nvidia-l4t-3d-core SHA256SUMS.debs))
[ ! -e $OUT ] || { echo "$OUT exists, move it aside first"; exit 1; }; mkdir -p $OUT
X=$(mktemp -d); dpkg-deb -x $J/debs/nvidia-l4t-3d-core_35.6.5-20260701022834_arm64.deb $X
T=usr/lib/aarch64-linux-gnu/tegra; TE=usr/lib/aarch64-linux-gnu/tegra-egl

finish() {  # $1 package dir, $2 name, $3 version
  local P=$1 N=$2 PV=${3:-$V}
  (cd $P && find . -type f ! -path './DEBIAN/*' -printf '%P\n' | sort | xargs -r md5sum > DEBIAN/md5sums)
  sed -i "s/^Installed-Size: .*/Installed-Size: $(du -sk --exclude=DEBIAN $P | cut -f1)/" $P/DEBIAN/control
  dpkg-deb --root-owner-group -Zxz --build $P $OUT/${N}_${PV}_arm64.deb >/dev/null
}

# --- tx2nx-l4t-gl
P=$(mktemp -d); mkdir -p $P/DEBIAN $P/$T $P/$TE $P/usr/share/glvnd/egl_vendor.d $P/usr/share/vulkan/icd.d $P/etc/ld.so.conf.d $P/usr/share/doc/tx2nx-l4t-gl
cp -a $X/$T/libGLX_nvidia.so.0 $P/$T/
for l in glcore eglcore glsi glvkspirv rmapi-tegra rtcore; do cp -a $X/$T/libnvidia-$l.so.35.6.5 $P/$T/; done
cp -a $X/$T/nvidia_icd.json $P/$T/
cp -a $X/$TE/libEGL_nvidia.so.0 $X/$TE/libGLESv2_nvidia.so.2 $X/$TE/libGLESv1_CM_nvidia.so.1 $X/$TE/nvidia.json $P/$TE/
cp -a $X/usr/share/glvnd/egl_vendor.d/10_nvidia.json $P/usr/share/glvnd/egl_vendor.d/
ln -s ../../../lib/aarch64-linux-gnu/tegra/nvidia_icd.json $P/usr/share/vulkan/icd.d/nvidia_icd.json
echo /usr/lib/aarch64-linux-gnu/tegra-egl > $P/etc/ld.so.conf.d/tx2nx-l4t-tegra-egl.conf
cp -a $X/usr/share/doc/nvidia-tegra/LICENSE.* $X/usr/share/doc/nvidia-l4t-3d-core/copyright $P/usr/share/doc/tx2nx-l4t-gl/
cat > $P/DEBIAN/control <<EOT
Package: tx2nx-l4t-gl
Version: $V
Architecture: arm64
Maintainer: tx2nx-u26 (local build)
Installed-Size: 0
Depends: libc6, tx2nx-l4t-cuda (= $V), libglvnd0, libegl1, libx11-6, libxext6
Section: non-free/libs
Priority: optional
Description: NVIDIA L4T R35.6.5 OpenGL, GLES, EGL, GLX and Vulkan for Jetson TX2 NX
 NVIDIA's files from nvidia-l4t-3d-core 35.6.5, unchanged, without NVIDIA's maintainer scripts.
EOT
printf '#!/bin/sh\nset -e\n[ "$1" = configure ] && ldconfig || true\n' > $P/DEBIAN/postinst
printf '#!/bin/sh\nset -e\n[ "$1" = remove ] && ldconfig || true\n' > $P/DEBIAN/postrm
chmod 755 $P/DEBIAN/postinst $P/DEBIAN/postrm
finish $P tx2nx-l4t-gl; rm -rf $P

# --- tx2nx-l4t-x11
P=$(mktemp -d); XO=usr/lib/tx2nx-xorg
mkdir -p $P/DEBIAN $P/$XO/modules/extensions $P/$XO/modules/drivers $P/$XO/modules/input $P/etc/X11/tx2nx-xorg.conf.d $P/usr/share/doc/tx2nx-l4t-x11 $P/usr/lib/udev/rules.d
cp -a $RF/usr/lib/xorg/Xorg $P/$XO/
cp -a $RF/usr/lib/xorg/modules/libfb.so $RF/usr/lib/xorg/modules/libwfb.so $P/$XO/modules/
cp -a $RF/usr/lib/xorg/modules/extensions/libglx.so $P/$XO/modules/extensions/
cp -a $RF/usr/lib/xorg/modules/input/libinput_drv.so $P/$XO/modules/input/
cp -a $X/usr/lib/xorg/modules/drivers/nvidia_drv.so $P/$XO/modules/drivers/
cp -a $X/usr/lib/xorg/modules/extensions/libglxserver_nvidia.so $P/$XO/modules/extensions/
cp -a $RF/usr/share/doc/xserver-xorg-core/copyright $P/usr/share/doc/tx2nx-l4t-x11/copyright.xserver-xorg-core
cp -a $RF/usr/share/doc/xserver-xorg-input-libinput/copyright $P/usr/share/doc/tx2nx-l4t-x11/copyright.xserver-xorg-input-libinput
# Without an InputClass the X server ignores every keyboard and mouse (no xserver-xorg-input-libinput conf in 26.04).
install -m 644 "$(dirname "$0")/40-libinput.conf" $P/etc/X11/tx2nx-xorg.conf.d/40-libinput.conf
cat > $P/etc/X11/tx2nx-xorg.conf <<'EOT'
# Jetson TX2 NX display through NVIDIA's L4T R35.6.5 X driver (tx2nx-l4t-x11).
# Read only by the X server 1.20 in /usr/lib/tx2nx-xorg.
Section "Module"
    Disable "dri"
EndSection

Section "Device"
    Identifier "Tegra0"
    Driver "nvidia"
    Option "AllowEmptyInitialConfiguration" "true"
EndSection
EOT
cat > $P/usr/lib/udev/rules.d/99-tx2nx-l4t-display.rules <<'EOT'
# Jetson TX2 NX: display and host1x devices for the video group (as NVIDIA's 99-tegra-devices.rules).
ACTION=="remove", GOTO="tx2nx_display_end"
KERNEL=="tegra_dc*|nvhost*|nvmap", GROUP="video", MODE="0660"
LABEL="tx2nx_display_end"
EOT
cat > $P/DEBIAN/control <<EOT
Package: tx2nx-l4t-x11
Version: $XV
Architecture: arm64
Maintainer: tx2nx-u26 (local build)
Installed-Size: 0
Depends: libc6, tx2nx-l4t-gl (= $V), xserver-common, x11-xkb-utils, xkb-data, libaudit1, libbsd0, libdbus-1-3, libdrm2, libgcrypt20, libgl1, libinput10, libpciaccess0, libpixman-1-0, libselinux1, libsystemd0, libudev1, libunwind8, libxau6, libxdmcp6, libxfont2, libxshmfence1
Section: non-free/x11
Priority: optional
Description: X server 1.20 with NVIDIA L4T R35.6.5 X driver for Jetson TX2 NX
 Xorg and its libinput driver from Ubuntu 20.04 (xserver-xorg-core 2:1.20.13-1ubuntu1~20.04.20,
 xserver-xorg-input-libinput 0.29.0-1) in /usr/lib/tx2nx-xorg, beside 26.04's own X server,
 with NVIDIA's X driver and GLX module from nvidia-l4t-3d-core 35.6.5. Start it as
 /usr/lib/tx2nx-xorg/Xorg -modulepath /usr/lib/tx2nx-xorg/modules -config /etc/X11/tx2nx-xorg.conf
 -configdir /etc/X11/tx2nx-xorg.conf.d
EOT
printf '#!/bin/sh\nset -e\n[ "$1" = configure ] && udevadm trigger --subsystem-match=tegra_dc_ctrl --subsystem-match=graphics 2>/dev/null || true\n' > $P/DEBIAN/postinst
chmod 755 $P/DEBIAN/postinst
finish $P tx2nx-l4t-x11 $XV; rm -rf $P $X
(cd $OUT && sha256sum *.deb > SHA256SUMS && cat SHA256SUMS)
for d in $OUT/*.deb; do echo "== $(basename $d) $(dpkg-deb -c $d | wc -l) entries, $(du -h $d | cut -f1)"; done
