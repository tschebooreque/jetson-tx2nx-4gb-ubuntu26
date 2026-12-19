# How it works

## Boot chain

```
QSPI (stock R32.7, untouched): MB1 -> MB2 -> CBoot -> U-Boot 2020.04
  -> eMMC APP partition (mmcblk0p1): /boot/extlinux/extlinux.conf
     -> LINUX  /boot/Image-5.10-tx2nx-k11      (Linux 5.10.216, this project)
        INITRD /boot/initrd-tx2nx-u26          (small initrd: mounts mmcblk0p1, switches into /u26)
        FDT    /boot/dtb/tx2nx-u26-emmc-hdr40-p1.dtb
        APPEND quiet root=/dev/mmcblk0p1 ... u26dir=/u26 arm-smmu.disable_bypass=0
```

The Ubuntu 26.04 root lives in the directory `/u26` of the same ext4 file system that held the stock
18.04 root. The initrd mounts `mmcblk0p1` and bind-mounts `/u26` as the new root (`u26dir=`).
The stock 18.04 files can stay beside it or be removed (`scripts/emmc/rm1804.sh`); `/boot` is shared
and keeps the stock bootloader's expectations.

`APPEND` does not include `${cbootargs}`: CBoot's arguments would move the console to UARTA and set
`isolcpus=1-2` (Denver cores off). `arm-smmu.disable_bypass=0` lets the display engine, which the
bootloader leaves scanning out its splash, keep working until tegradc takes over.

## Kernel

OE4T `linux-tegra-5.10` (NVIDIA Jetson Linux R35.6 sources) supports Tegra194/234 only. For the TX2 NX
(Tegra186) the patches add or carry back from R32.7.6:

| Area | What was needed |
|---|---|
| Device tree, GPIO, USB | P3636 + P3509 DTS, gpio-tegra186 probe deferral, xhci debug output (0001) |
| GPU (nvgpu) | GP10B HAL and platform for Tegra186, fuse fallback, R32.7 PMU ucode, host1x syncpoints, railgating + ELPG (0002–0007, 0009, 0010) |
| host1x (nvhost) | Tegra186 host1x on R35's host1x code with host1x5 registers; stream IDs; VIC/NVENC/NVDEC/NVJPG clients (0008, 0011, 0013, 0015) |
| nvmap / sync | JetPack 4 user-space interfaces (handles as fds, R32 requests) (0012, 0014) |
| PCIe | clear AFI sideband messages, as R32 does (0016) |
| Display (tegradc) | eMMC boot ordering: wait for the DDC I2C adapter (0017) |
| cpufreq | tegra186-cpufreq with one policy per cluster (A57 = cpu0,3–5, Denver = cpu1–2) (0018); MCE cluster C-state CC1 and Denver request restore (0019) |
| SError | R32 SError hooks and Tegra186 machine-check handlers (0020); SYSRAM limited to the BPMP IPC window in the device tree |

## User space

Ubuntu 26.04.1 from `ubuntu-base`, plus three locally built packages that repack NVIDIA's files unchanged:

- `tx2nx-l4t-cuda`: CUDA 11.4 driver and Tegra libraries from L4T R35.6.5.
- `tx2nx-l4t-gl`: OpenGL/GLES/EGL/GLX/Vulkan from L4T R35.6.5.
- `tx2nx-l4t-x11`: X server 1.20 (Ubuntu 20.04's, as NVIDIA's R35 X driver needs ABI 24) installed in
  `/usr/lib/tx2nx-xorg` beside 26.04's own, with NVIDIA's X driver; LightDM starts it.

Hardware video was tested with JetPack 4 (L4T R32.7.6) GStreamer plugins and libraries unpacked into a
scratch folder; they are not packaged yet (see known issues).

Power modes use NVIDIA's R32.7 `nvpmodel` binary and p3636 configuration through a small wrapper
(the binary only accepts clock limits when `/proc/version` reports 4.9; the wrapper shows it a 4.9
line in a private mount namespace) and an adapted `jetson_clocks`.
