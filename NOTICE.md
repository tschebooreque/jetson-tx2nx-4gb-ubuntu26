# Notices

## This repository

Scripts, patches and documentation in this repository were written for this project and are
licensed under the **GNU General Public License, version 2** (GPL-2.0-only), see [LICENSE](LICENSE).
Kernel patches and device trees are GPL-2.0 like the code they modify.

The device-tree generators graft nodes from the mainline Linux v6.12 Tegra186 device trees (GPL-2.0)
and NVIDIA's stock L4T R32.7 Jetson-IO 40-pin overlay for the P3636/P3509 boards.

## Third-party software used by the build scripts (not included here)

- **Linux kernel 5.10** from [OE4T linux-tegra-5.10](https://github.com/OE4T/linux-tegra-5.10)
  (NVIDIA Jetson Linux R35 sources): GPL-2.0. Parts of the Tegra186 support are carried back from
  NVIDIA's L4T R32.7.6 kernel 4.9 sources (GPL-2.0).
- **Ubuntu 26.04 packages:** the licences of the individual packages.
- **NVIDIA Jetson Linux (L4T) R35.6.5 and R32.7.6 user-space components** (GL, X driver, CUDA driver,
  multimedia libraries, firmware): NVIDIA Software License Agreement for Jetson Linux. The package
  scripts repack NVIDIA's files unchanged for local use; do not redistribute the resulting packages
  unless NVIDIA's licence allows it.
- Ubuntu 20.04's X server 1.20.13 and its libinput driver (MIT/X11 licences), taken from NVIDIA's
  JetPack 5.1.7 sample root file system.

Patches 0012–0014 (nvmap/nvhost/sync_file for JetPack 4 user space) come from the author's
Jetson Nano Ubuntu 26.04 port, which builds on
[jetson-nano-ubuntu-26](https://github.com/igsova/jetson-nano-ubuntu-26) (MIT; kernel patches
GPL-2.0-only); they are adapted to Tegra186 where needed.

NVIDIA, Jetson and CUDA are trademarks of NVIDIA Corporation. Ubuntu is a trademark of Canonical Ltd.
Auvidea is a trademark of Auvidea GmbH. This project is independent and not affiliated with or
endorsed by any of them.
