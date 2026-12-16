# Hardware status

Jetson TX2 NX (P3636-0001, 4 GB, 16 GB eMMC) on an Auvidea JN30D, Ubuntu 26.04.1, kernel
5.10.216-tx2nx-t4 #11, DTB `tx2nx-u26-emmc-hdr40-p1`. State of 16.12.2026.

**works**: tested; **partly**: works with a limitation; **no**: does not work yet; **untested**: driver present, no test.

| Block | State | How it was tested / what is left |
|---|---|---|
| Boot from eMMC | works | stock bootloader + extlinux, fallback entries; 11 s to graphical.target (systemd-analyze) |
| eMMC | works | HS400 157 MHz, 223 MB/s read, 57 MB/s write, no tuning errors (needs `max-clk-limit` in the DT) |
| CPU 4× A57 + 2× Denver | works | 6 cores online at 2.04 GHz; cpufreq per cluster; limits verified by loop timing |
| Power modes | works | `nvpmodel` MAXN (default), MAXQ, MAXP_CORE_ALL, MAXP_CORE_ARM; `jetson_clocks`; mode kept across reboots; no EMC cap |
| RAM 4 GB | works | 3.5 GB available to Linux |
| Ethernet | works | DHCP, SSH; a rare "Failed to reset the dma" on first open is retried by a service |
| USB host 2.0/3.0 | works | keyboard, mouse; USB 3.0 storage not tested |
| USB device mode | works | RNDIS + ECM bridge 192.168.55.1, DHCP for the host, serial console on ttyGS0 |
| GPU GP10B, CUDA 11.4 | works | deviceQuery, vectorAdd, CUDA samples; ELPG on; railgating off as in stock L4T (no idle saving measured) |
| host1x | works | real syncpoints, channels |
| NVDEC H.264/H.265 | works | 1080p 300/300 frames, luma bit-identical to libav |
| NVENC H.264/H.265 | works | 1080p, Y 31.5 dB, U/V 40+ dB against the source |
| NVJPG | works | `nvjpegdec`, `nvv4l2decoder mjpeg=1` |
| VIC (`nvvidconv`) | works | scaling and formats; BT.601 luma bit-exact. BT.709 input is converted to BT.601 by NVIDIA's R32.7.6 library (same on a Jetson Nano) |
| HDMI | works | 1920×1080@60 from EDID, underflows 0; monitor sleep (DPMS) and wake |
| Desktop on the GPU | works | LightDM + XFCE on X 1.20 + NVIDIA X driver, OpenGL 4.6, glxgears ~2400 fps |
| HDMI audio | works | tegra-hda, ELD from the monitor; default ALSA output |
| APE audio (I2S, DMIC) | works | I2S1 playback, DMIC1 capture; I2S1 on the 40-pin header |
| PCIe / NVMe M.2 | works | Gen2 x2, 709 MB/s read; data verified |
| Fan (PWM) | works | pwm-fan by temperature: off below 45 °C, 50/63/78/100 % from 45/55/65/75 °C |
| Fan speed (tach) | no | no pulses reach the tach unit on the JN30D |
| Temperatures | partly | a57/denver/gpu/pll/always_on zones; cpu and aux zones return EINVAL |
| INA3221 power monitor | works | hwmon ina3221 (shunt values in the DT are ×1000) |
| 40-pin SPI1/SPI2 | partly | `/dev/spidev0.0–1.1`, GPC DMA, 16 B and 4 KiB transfers; no external device tested |
| 40-pin I2C | untested | bus numbering as in stock R32 (i2c-0 = 3160000, i2c-1 = c240000); module EEPROM at 7-0050 |
| 40-pin I2S1 | partly | muxed to dap1; no external codec tested |
| 40-pin UART | partly | UARTC (ttyS2) = console on pins 8/10; RTS/CTS muxed; no ttyTHS (8250 driver) |
| 40-pin GPIO | untested | gpiochip0–2 present |
| CSI cameras | no | R35 has no Tegra186 VI4 driver; port from R32.7.6 needed |
| RTC, watchdog | untested | /dev/rtc0–1, /dev/watchdog0 (used by systemd) |
| DisplayPort | — | not wired on the JN30D |
| Wi-Fi / Bluetooth | — | not on the JN30D |
