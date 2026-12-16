# Jetson TX2 NX · Ubuntu 26.04

Ubuntu 26.04 LTS with an XFCE desktop for the NVIDIA Jetson TX2 NX module (P3636-0001),
running from the module's own eMMC, on an Auvidea JN30D carrier board.

NVIDIA's last software for the TX2 NX is L4T R32.7 with Ubuntu 18.04 and kernel 4.9. This
project runs a Linux 5.10 kernel (NVIDIA Jetson Linux R35 sources, as packaged by OE4T) with the
TX2 (Tegra186) support that R35 dropped carried back, and an Ubuntu 26.04.1 root on top.

> **Status:** porting kit, tested on one module and one carrier board. There is no ready-made
> image yet: this repository holds the kernel patches, device tree, build and install scripts and
> the notes needed to reproduce the system. Use it at your own risk. Nothing here writes to the
> module's QSPI boot flash or eFuses; the eMMC installation changes files in the APP partition only.

## What works

See [docs/hardware.md](docs/hardware.md) for the full table and how each item was tested.

- Boot from eMMC in about 11 s (kernel 3 s + userspace 8 s); eMMC in HS400 at 157 MHz (223 MB/s read)
- All six CPU cores (4× Cortex-A57 + 2× Denver) with cpufreq per cluster; `nvpmodel` power modes
  (MAXN by default) and `jetson_clocks`; `jtop`
- GPU (GP10B) with OpenGL 4.6 desktop (NVIDIA's X driver) and CUDA 11.4; ELPG on, railgating off as in stock L4T
- Real host1x; hardware video: NVDEC (H.264/H.265), NVENC (H.264/H.265), NVJPG, VIC (`nvvidconv`)
- HDMI 1920×1080 with monitor sleep and wake (DPMS), HDMI audio
- Ethernet, USB 2.0/3.0 host, USB device mode (network 192.168.55.1 + serial console, like stock L4T)
- PCIe / NVMe (M.2)
- Fan control by temperature (PWM), INA3221 power monitor, temperatures
- 40-pin header with NVIDIA's stock Jetson-IO pin assignment: I2S1, SPI1/SPI2 (`/dev/spidev*`), I2C, UART
- Audio processing engine (APE): I2S and DMIC

## Not working / not done

- **CSI cameras:** R35 has no Tegra186 VI4 capture driver; it would have to be ported from R32.7.6.
- **Fan speed (tach):** no pulses reach the tach unit on the JN30D.
- See [docs/known-issues.md](docs/known-issues.md).

## Repository layout

| Path | Contents |
|---|---|
| `patches/kernel/` | One patch per change, on top of OE4T `linux-tegra-5.10` (see [patches/README.md](patches/README.md)) |
| `kernel/` | Kernel configuration used for the tested build |
| `dts/` | Device tree of the tested system (decompiled) and how it is built ([dts/README.md](dts/README.md)) |
| `tools/` | Device-tree generators (display, fan, audio, 40-pin) and test helpers |
| `scripts/build/` | Build host: L4T library packages (GL/X11, CUDA), Ubuntu 26.04 root, kexec test |
| `scripts/emmc/` | On the board: put the 26.04 root, kernel and DTB on the eMMC and add boot entries |
| `scripts/setup/` | On the board: desktop, power modes, jtop, keys, Ethernet retry, USB device mode, DPMS |
| `overlay/` | Configuration files copied into the root as they are |
| `docs/` | [Architecture](docs/architecture.md), [hardware](docs/hardware.md), [eMMC install](docs/install-emmc.md), [known issues](docs/known-issues.md), [benchmark vs 18.04](docs/benchmark.md), [sources](docs/sources.md) |

## Safety

Read [SAFETY.md](SAFETY.md) before running anything on a board.

## Licence

GPL-2.0-only, see [LICENSE](LICENSE) and [NOTICE.md](NOTICE.md). NVIDIA's binaries are not part
of this repository; the package build scripts take them from NVIDIA's own L4T packages.
