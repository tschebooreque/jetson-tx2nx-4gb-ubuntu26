# Sources

| Component | Source |
|---|---|
| Kernel | [OE4T linux-tegra-5.10](https://github.com/OE4T/linux-tegra-5.10), commit `050b88cc9d0ffc4ace5f54ea0bc3f2b46f163486`, plus `patches/kernel/` |
| Tegra186 code carried back | NVIDIA L4T R32.7.6 kernel 4.9 sources (`public_sources.tbz2`) |
| Device tree | kernel's `tegra186-p3509-0000+p3636-0001.dts`, display nodes from R32.7.6, audio/GPC DMA/SPI from mainline Linux v6.12 `tegra186.dtsi`, 40-pin pinmux from NVIDIA's stock Jetson-IO overlay `tegra186-p3636-0001-p3509-0000-a01-hdr40.dtbo` |
| Root file system | `ubuntu-base-26.04.1-base-arm64.tar.gz` (checked against Ubuntu's signed SHA256SUMS) + Ubuntu 26.04 archive |
| GL, X driver, CUDA driver | NVIDIA L4T R35.6.5 `nvidia-l4t-core`, `nvidia-l4t-cuda`, `nvidia-l4t-3d-core` (JetPack 5.1.x repository) |
| X server 1.20 | Ubuntu 20.04 `xserver-xorg-core 2:1.20.13-1ubuntu1~20.04.20`, `xserver-xorg-input-libinput 0.29.0-1` (from NVIDIA's JetPack 5.1.7 sample root) |
| CUDA 11.4 runtime | NVIDIA's CUDA 11.4 `.deb` packages from SDK Manager (JetPack 5.1.x) |
| nvpmodel, jetson_clocks | stock L4T R32.7 files of the module's original installation |
| Video user space (tests) | NVIDIA L4T R32.7.6 `nvidia-l4t-gstreamer`, `-multimedia`, `-camera`, `-core`, `-cuda`, `-3d-core` |
| GPU firmware | L4T R32.7.6 gp10b firmware (PMU ucode accepted by patch 0004) |
