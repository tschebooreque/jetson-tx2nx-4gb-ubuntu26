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
