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

## Patches taken from jetson-nano-ubuntu-26

Three kernel patches here are based on patches from the public repository
[igsova/jetson-nano-ubuntu-26](https://github.com/igsova/jetson-nano-ubuntu-26) (Copyright (c) 2026 igsova;
repository MIT, kernel patches GPL-2.0-only):

- 0012 = its `patches/jp5` 0023–0026 (nvmap R32 rw-handle requests, nvhost R32 fence names, sync_file
  requests of JetPack 4 user space), unchanged;
- 0013 = its 0029 (VIC FCE microcode setup), extended here for the Tegra186 VIC power-on;
- 0014 = its 0003 (nvmap handles as file descriptors), unchanged.

Everything else in this repository was written for this project.

NVIDIA, Jetson and CUDA are trademarks of NVIDIA Corporation. Ubuntu is a trademark of Canonical Ltd.
Auvidea is a trademark of Auvidea GmbH. This project is independent and not affiliated with or
endorsed by any of them.
