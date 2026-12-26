# Known issues

- **CSI cameras do not work.** NVIDIA's R35 kernel sources carry only the VI5 capture driver
  (Tegra194/234). The Tegra186 VI4 driver and the Tegra186 NVCSI parts would have to be ported from
  the L4T R32.7.6 kernel.
- **Fan speed reads 0.** The JN30D does not route the fan's tach signal to the module's tach input
  (no edges on any free GPIO either). Fan control itself works.
- **Hardware video user space is not packaged.** NVDEC/NVENC/NVJPG/VIC were tested with NVIDIA's
  JetPack 4 (R32.7.6) GStreamer plugins and libraries unpacked into a scratch folder.
- **Kernel warnings at every display enable** (boot, wake from DPMS): `program_la` "Read/Write
  before MC init'ed". NVIDIA's memory-controller helper is not initialised with the mainline MC node;
  the latency-allowance writes are skipped. Harmless.
- **Ethernet:** rarely the first open fails with "Failed to reset the dma"; `tx2nx-eth0-retry.service`
  brings the interface up again.
- **cpu and aux thermal zones** return EINVAL.
- **Keep `quiet` on the kernel command line.** Without it every kernel message goes synchronously to the
  115200-baud UART console and the kernel phase takes ~50 s instead of ~3 s.
- **GPU device-memory copies are ~7 % slower than on stock 18.04** (same 1600 MHz EMC); the GPU runs without the SMMU, so nvgpu
  disables 64K big pages. Putting it behind the SMMU (as stock) makes the PMU secure boot (LSF) fail; it needs a port
  of R32's gp10b SMMU/ACR handling. Programming the memory-controller latency settings was tried and made no difference.
- **USB keyboards** may log `-71` (EPROTO) errors at enumeration; they work afterwards.

## Fixed: SError panics (Denver cluster idle state, then a SYSRAM read)

Earlier builds died with "Asynchronous SError Interrupt" (code 0xbf40c000) on all cores at once: under full CPU+GPU
load within minutes with the Denver cores at 2035 MHz, and at idle after hours, also with Denver capped at 1.8 GHz.

**Step 1, patch 0019.** Stock L4T R32 tells the MCE the deepest cluster idle state it may use (cluster railgate CC7 is
disabled in its device tree) and re-sends the Denver frequency request after a core power-down; the 5.10 kernel did
neither, and the MCE counters showed the Denver cluster in CC7. Patch 0019 sets the cluster C-state on every CPU
(`tegra186_cpufreq.cluster_cstate`, default 1 = CC1 clock gate) and restores the request. With it the panics became
rare (3 h full load clean), but one more SError came after 3 h 07 min.

**Step 2, patch 0020 and the device tree.** Patch 0020 ports R32's SError hook and the Tegra186 machine-check handlers,
so the kernel names the source before it panics. They reported a read of `0x3004be80` in SYSRAM that failed the
security (GSC) check. Our device tree described the whole SYSRAM (`sram@30000000`, 320 KB) as `mmio-sram`; the kernel
then maps memory that firmware protects, and a (speculative) access to it raises the SError. Stock R32 has no such node.
The device tree now gives the kernel only the BPMP IPC window it needs: `sram@30000000` with
`reg = <0 0x3004e000 0 0x2000>` (children `sram@4e000` and `sram@4f000`, 4 KB each); `/proc/iomem` shows
`3004e000-3004ffff`.

With both: 3 h full CPU+CUDA+glmark2 load clean on two modules (8465 and 8589 GPU runs without error), a 3 h run via
kexec clean, 1 day 16 h idle without a reset, and then 7 days of full CPU+CUDA+glmark2 load on both modules
without a reset or error (425 140 and 437 164 CUDA runs, see the benchmark). `scripts/setup/denver-cap.sh` is no longer needed; it stays as a
fallback. The fix is a working hypothesis backed by these runs, not by NVIDIA documentation.
