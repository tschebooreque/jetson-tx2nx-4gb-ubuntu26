#!/bin/bash
# Build host (x86_64 Ubuntu): build tx2nx-l4t-cuda (CUDA 11.4 driver from L4T R35.6.5 for the TX2 NX on 26.04)
# and collect NVIDIA's CUDA 11.4 runtime .debs from the local SDK repo.
# Package = NVIDIA's files only, unchanged: every file of nvidia-l4t-core and nvidia-l4t-cuda
# under usr/lib/aarch64-linux-gnu (tegra libs, libcuda/libnvcucompat links), libnvidia-ptxjitcompiler
# from nvidia-l4t-3d-core, /etc/ld.so.conf.d/nvidia-tegra.conf. No maintainer scripts of NVIDIA's
# (their preinst refuses non-T194/T234 boards), no nvphsd, no /etc/nv_tegra_release.
set -euo pipefail
W=${W:-$HOME/tx2nx-u26}; J=$W/jp5; OUT=$W/cuda-debs; V=35.6.5-20260701022834+u26.1
SDK=${SDK:-$HOME/Downloads/nvidia/sdkm_downloads}   # SDK Manager download folder (JetPack 5.1.x)
rm -rf $OUT $W/pkg-l4t-cuda; mkdir -p $OUT; P=$W/pkg-l4t-cuda; mkdir -p $P/DEBIAN
(cd $J && sha256sum -c --quiet <(grep nvidia-l4t SHA256SUMS.debs))
X=$(mktemp -d)
for d in core cuda 3d-core; do mkdir $X/$d; dpkg-deb -x $J/debs/nvidia-l4t-${d}_35.6.5-20260701022834_arm64.deb $X/$d; done
mkdir -p $P/usr/lib/aarch64-linux-gnu/tegra $P/etc/ld.so.conf.d
cp -a $X/core/usr/lib/aarch64-linux-gnu/tegra/. $P/usr/lib/aarch64-linux-gnu/tegra/
cp -a $X/cuda/usr/lib/aarch64-linux-gnu/. $P/usr/lib/aarch64-linux-gnu/
cp -a $X/3d-core/usr/lib/aarch64-linux-gnu/tegra/libnvidia-ptxjitcompiler.so.* $P/usr/lib/aarch64-linux-gnu/tegra/
cp -a $X/core/etc/ld.so.conf.d/nvidia-tegra.conf $P/etc/ld.so.conf.d/
mkdir -p $P/usr/share/doc/tx2nx-l4t-cuda; cp -a $X/core/usr/share/doc/nvidia-tegra/* $P/usr/share/doc/tx2nx-l4t-cuda/
SIZE=$(du -sk --exclude=DEBIAN $P | cut -f1)
cat > $P/DEBIAN/control <<EOT
Package: tx2nx-l4t-cuda
Version: $V
Architecture: arm64
Maintainer: tx2nx-u26 (local build)
Installed-Size: $SIZE
Depends: libc6, libstdc++6
Provides: nvidia-l4t-cuda (= 35.6.5-20260701022834)
Section: non-free/libs
Priority: optional
Description: CUDA 11.4 driver of L4T R35.6.5 for Jetson TX2 NX on Ubuntu 26.04
 NVIDIA's libcuda and the libnvrm/libnvos libraries it needs, from nvidia-l4t-core,
 nvidia-l4t-cuda and nvidia-l4t-3d-core 35.6.5 (files unchanged), without NVIDIA's
 maintainer scripts. Needs the tx2nx kernel's nvgpu (GP10B) and nvhost (T186 host1x).
EOT
printf '#!/bin/sh\nset -e\n[ "$1" = configure ] && ldconfig || true\n' > $P/DEBIAN/postinst
printf '#!/bin/sh\nset -e\n[ "$1" = remove ] && ldconfig || true\n' > $P/DEBIAN/postrm
chmod 755 $P/DEBIAN/postinst $P/DEBIAN/postrm
(cd $P && find . -type f ! -path './DEBIAN/*' -printf '%P\n' | sort | xargs md5sum > DEBIAN/md5sums)
dpkg-deb --root-owner-group -Zxz --build $P $OUT/tx2nx-l4t-cuda_${V}_arm64.deb >/dev/null
rm -rf $X
# NVIDIA CUDA 11.4 runtime (= cuda-libraries-11-4) from the local repo .deb, unchanged
R=$(mktemp -d)
dpkg-deb --fsys-tarfile $SDK/cuda-repo-l4t-11-4-local_11.4.19-1_arm64.deb | tar -x -C $R ./var/cuda-repo-l4t-11-4-local/
B=$R/var/cuda-repo-l4t-11-4-local
for p in cuda-libraries-11-4 cuda-cudart-11-4 cuda-nvrtc-11-4 libcublas-11-4 libcufft-11-4 libcudla-11-4 libcurand-11-4 libcusolver-11-4 libcusparse-11-4 libnpp-11-4 cuda-toolkit-11-4-config-common cuda-toolkit-11-config-common cuda-toolkit-config-common; do
  f=$(awk -v p=$p '/^Package:/{x=($2==p)} x&&/^Filename:/{print $2;exit}' $B/Packages)
  s=$(awk -v p=$p '/^Package:/{x=($2==p)} x&&/^SHA256:/{print $2;exit}' $B/Packages)
  echo "$s  $B/${f#./}" | sha256sum -c --quiet
  cp $B/${f#./} $OUT/
done
rm -rf $R
(cd $OUT && sha256sum *.deb > SHA256SUMS && cat SHA256SUMS && du -sh .)
dpkg-deb -c $OUT/tx2nx-l4t-cuda_${V}_arm64.deb | wc -l
