# Kernel patches

Base: [OE4T linux-tegra-5.10](https://github.com/OE4T/linux-tegra-5.10) commit
`050b88cc9d0ffc4ace5f54ea0bc3f2b46f163486`. Apply in order with `git am patches/kernel/*.patch`.

| Patch | Problem it solves |
|---|---|
| 0001 | P3636/P3509 device tree for 5.10, gpio-tegra186 probe deferral, xhci debug output, UARTC console |
| 0002 | nvgpu: GP10B (Tegra186) HAL and platform — R35 nvgpu has no Pascal/Tegra186 support |
| 0003 | nvgpu: read GPU fuses with tegra_fuse_readl when nvmem cells are missing (Tegra186 DT) |
| 0004 | nvgpu: accept the gp10b PMU ucode from L4T R32.7.x |
| 0005 | nvgpu: railgating off (superseded by 0010) |
| 0006 | nvgpu: set channel syncpoints only when syncpoints are in use |
| 0007 | nvgpu: ELPG off (superseded by 0010) |
| 0008 | nvhost: Tegra186 host1x on R35's host1x code (R32.7.6 t186 data, host1x5 registers) |
| 0009 | nvgpu: take host1x via `nvidia,host1x` (no syncpoint shim on Tegra186) |
| 0010 | nvgpu: railgating and ELPG back on, with host1x syncpoints in place |
| 0011 | nvhost: Tegra186 VIC, NVENC, NVDEC and NVJPG clients |
| 0012 | nvmap/nvhost/sync_file: JetPack 4 user-space requests (from igsova/jetson-nano-ubuntu-26 0023–0026, see NOTICE) |
| 0013 | nvhost: VIC FCE setup (based on igsova/jetson-nano-ubuntu-26 0029) and Tegra186 VIC power-on |
| 0014 | nvmap: handles as file descriptors (from igsova/jetson-nano-ubuntu-26 0003, see NOTICE) |
| 0015 | nvhost: Tegra186 stream IDs — use the device's only IOMMU ID for any VM id (engine hangs otherwise) |
| 0016 | PCI tegra: clear AFI sideband messages on Tegra186, as R32 does (interrupt storm otherwise) |
| 0017 | tegradc: on eMMC boot, defer until the DDC I2C adapter exists |
| 0018 | cpufreq tegra186: one policy per cluster so Denver and A57 limits work |
| 0019 | cpufreq tegra186: deepest cluster C-state to the MCE (CC1) and Denver request restore; makes the SError panics rare |
| 0020 | arm64 SError hooks and Tegra186 machine-check handlers (from R32): name the source of an SError before the panic |

0005 and 0007 are kept in the history because later patches build on them; the end state has
railgating and ELPG enabled.
