#!/usr/bin/env python3
# Add NVIDIA's T18x MC node (as stock R32) so nvidia/.../mc.c maps the MC and the latency-allowance/PTSA code
# (tegra18x_la.c, display program_la) really writes its settings. No interrupts/int_mask: mcerr init stops early,
# mainline tegra186-mc keeps the MC error IRQ. of_iomap only, so no region clash with memory-controller@2c00000.
# Usage: mkmc.py in.dts out.dts
import sys
s = open(sys.argv[1]).read()
regs = " ".join("0x00 0x%x 0x00 0x10000" % (0x2c10000 + i * 0x10000) for i in range(10))
node = """
	mc {
		compatible = "nvidia,tegra-t18x-mc";
		reg-ranges = <0x01>;
		reg = <%s>;
		channels = <0x04>;
		status = "okay";
	};
""" % regs
assert "tegra-t18x-mc" not in s
i = s.index("\tmemory-controller@2c00000 {")
s = s[:i] + node.lstrip("\n") + "\n" + s[i:]
open(sys.argv[2], "w").write(s)
