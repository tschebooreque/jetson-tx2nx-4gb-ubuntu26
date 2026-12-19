# Device tree

`tx2nx-u26-emmc-k13.dts` is the decompiled DTB of the tested system (boot label `u26k13`, kernel k13);
`tx2nx-u26-emmc-p1.dts` is the step before it (boot label `u26p1`). The
Ethernet `local-mac-address` is removed: the root sets the module's own MAC from
`/chosen/nvidia,ether-mac` (udev rule in `build-tx2nx-u26-root.sh`).

It was built in steps, each tested on its own boot entry:

| Step | Tool | Change |
|---|---|---|
| base | kernel `tegra186-p3509-0000+p3636-0001.dtb` (patch 0001), edited by hand | host1x, GPU, video engine and PCIe nodes for the R35 drivers |
| d11 | `tools/mkdisp.py` (+ `r32-disp-imp-table.dtsi`) | R32.7.6-style tegradc display nodes (head0 → SOR1 HDMI) |
| f1 | `tools/mkfan.py` | PWM4 + pwm-fan with thermal trips, tach node, stock I2C bus numbering |
| e1 | by hand | `max-clk-limit = <196000000>` in `mmc@3460000` (eMMC ran at 6 MHz without it) |
| a3 | `tools/mkaudio.py` | APE audio graph from mainline v6.12 (ADMA semaphore reg, DUMMY DAI links) |
| p1 | `tools/mkhdr40.py` | pinmux node with the stock Jetson-IO 40-pin state, GPC DMA, SPI1/SPI2 + spidev |
| k13 | by hand | AXI bridge nodes for the bridge machine-check handler (patch 0020); `sram@30000000` limited to the BPMP IPC window `0x3004e000-0x3004ffff` (the whole 320 KB SYSRAM caused SError panics, docs/known-issues.md) |

`mkaudio.py` and `mkhdr40.py` need the mainline v6.12 TX2 NX DTB and NVIDIA's stock overlay
`tegra186-p3636-0001-p3509-0000-a01-hdr40.dtbo` (from the L4T R32.7 `/boot`) decompiled with `dtc`.
