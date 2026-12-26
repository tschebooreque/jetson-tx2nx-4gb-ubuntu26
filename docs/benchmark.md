# TX2 NX: Ubuntu 26.04 (kernel 5.10, this port) vs stock Ubuntu 18.04 (L4T R32.7.6, kernel 4.9) — 16.12.2026

Two TX2 NX modules (P3636-0001) on JN30D carriers, both MAXN (CPU 2.035 GHz, GPU 1.3 GHz), no jetson_clocks.
26.04: eMMC root, DTB p1, boot label u26q1. 18.04: stock, root on NVMe, isolcpus=1-2 (stock cmdline).
CPU/memory: the same static binary (bench.c, gcc-11 -O2) on both. GPU: gpubench.cu built on each board with its own
nvcc (11.4 / 10.2). Best of 3 runs (GPU: after warm-up). Scripts: bench/ (run.sh, bench.c, gpubench.cu).

| Test | 26.04 | 18.04 | Note |
|---|---|---|---|
| Kernel + userspace boot (systemd-analyze) | 3.3 s + 7.8 s = 11.1 s | 2.7 s + 4.1 s = 6.8 s | 26.04 was 50 s + 30 s before "quiet" and the eth retry fix |
| Memory used at idle | 0.55 GB | 2.1 GB | 18.04: 13 days up, desktop session |
| Integer, 1 thread (Mops) | 337 | 335 | same |
| Integer, all cores | 2017 | 1281 | 18.04 keeps the 2 Denver cores isolated |
| Float, 1 thread | 126.6 | 125.7 | same |
| Float, all cores | 757 | 469 | as above |
| Memory copy / triad (GB/s) | 8.1 / 6.9 | 8.2 / 7.1 | same |
| openssl sha256, 6 processes (16 KiB blocks) | 5.71 GB/s | 3.64 GB/s | OpenSSL 3 vs 1.1 |
| openssl sha256, 1 process | 0.90 GB/s | 0.91 GB/s | same |
| gzip -6, 200 MB text | 15.9–18.9 s | 21.6 s | gzip 1.13 vs 1.6 |
| GPU FMA (GFLOPS) | 375 | 376 | same; with GPU railgating off (as stock) the first cold run gives 330 (18.04: 210) |
| GPU device copy (GB/s) | 35.9 | 38.5 | -7 %; EMC is 1600 MHz on both (the TX2 NX maximum); the GPU runs without SMMU, so without 64K big pages (see known issues) |
| CPU<->GPU copy, pinned (GB/s) | 21.2 | 18.2 | +16 % |
| deviceQuery | PASS (CUDA 11.4) | PASS (CUDA 10.2) | |
| Disk | eMMC: read ~240 MB/s, write 53–80 MB/s | NVMe: read ~750, write ~550 MB/s | different media, not comparable |

## glmark2 (800x600, vsync off, 3 runs each, 26.04 pinned to the A57 cores like stock's isolcpus)

| | Ubuntu 26.04 (glmark2 2023.01) | L4T R32.7.6 / 18.04 (glmark2 2014.03) |
|---|---|---|
| glmark2 | 4211 / 4267 / 4276, mean 4251 | 4325 / 4358 / 4365, mean 4349 |
| glmark2-es2 | 3727 / 3710 / 3702, mean 3713 | 4341 / 4356 / 4325, mean 4341 |

26.04 numbers: kernel k13, eMMC boot, HDMI 1920x1080 (kernel k12 gave 3916 / 3573). A second module without a monitor
(X at 640x480, no HDMI) gives 5098 / 4453; that is not comparable with a connected screen.

GPU-bound scenes (terrain, buffer, desktop, effect2d, jellyfish, shadow, ideas) are equal or 2-6 % faster on 26.04;
the difference is in scenes at 5000-7000 fps, where per-frame driver and X server overhead dominates. With the monitor
blanked (DPMS off) NVIDIA's driver presents at 1 frame per second, so wake the screen before benchmarking.

## Long stress (CPU on all six cores + GPU)

Stock 18.04: 3 h clean. 26.04 before patch 0019: kernel panic within minutes with Denver at 2035 MHz (and at idle after
hours). 26.04 with patch 0019, Denver at 2035 MHz: 3 h clean, 9381 GPU runs without error, but one SError after 3 h 07 min on a
later run. 26.04 with patch 0020 and the SYSRAM device tree fix (kernel k13, eMMC boot): 3 h CPU+CUDA+glmark2 clean on
two modules, 8465 and 8589 GPU runs without error, top temperature 47 °C (see known issues).

Then one week on the same two modules (eMMC boot, kernel k13 with the SYSRAM device tree fix), 2026-12-19 21:16 to
2026-12-26 18:00: CPU stress on all six cores, a CUDA loop and glmark2 under X, all at once. No reset on either module
(same boot ID for the whole week, uptime over 7 days), CUDA 425 140 and 437 164 runs without error, 2 028 glmark2
rounds each, no SError or machine-check report, no nvgpu error under load, top temperature 52 and 51 °C.
