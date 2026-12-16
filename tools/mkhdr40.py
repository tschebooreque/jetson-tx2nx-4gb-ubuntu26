#!/usr/bin/env python3
# TX2 NX 40-pin: add to our DT (decompiled a3/p0) the stock Jetson-IO hdr40 pinmux (I2S1, SPI1, SPI2,
# UARTC RTS/CTS, MCLK, gp pins) as the pinmux default state, GPC DMA (mainline v6.12 node) and the stock
# SPI1/SPI2 controllers with spidev on CS0/CS1. Usage: mkhdr40.py p0.dts hdr40.dts out.dts
# Phandles: bpmp 0x2, smmu 0x5 (ours); new nodes 0x40000+.
import re, sys
s, ov = open(sys.argv[1]).read(), open(sys.argv[2]).read()

# 1) pinmux state from the overlay: keep subnodes that set a function or config (drop pins-only nodes)
st = ov.index('exp-header-pinmux {')
depth, i = 0, ov.index('{', st)
for j in range(i, len(ov)):
    if ov[j] == '{': depth += 1
    elif ov[j] == '}':
        depth -= 1
        if depth == 0: break
block = ov[i + 1:j]
subs = re.findall(r'(\t*)(hdr40-pin\d+) \{\n(.*?)\n\t*\};', block, re.S)
kept = []
for ind, name, body in subs:
    if 'nvidia,function' in body or 'nvidia,tristate' in body:
        body = '\n'.join('\t\t\t\t' + l.strip() for l in body.splitlines() if l.strip())
        kept.append('\t\t\t%s {\n%s\n\t\t\t};' % (name, body))
state = ('\n\t\texp-header-pinmux {\n\t\t\tphandle = <0x40010>;\n' + '\n\n'.join(kept) + '\n\t\t};\n')
pm = s.index('pinmux@2430000 {')
pm_body = s.index('\n', pm) + 1
pm_end = s.index('\n\t};', pm)
s = s[:pm_body] + '\t\tpinctrl-names = "default";\n\t\tpinctrl-0 = <0x40010>;\n' + s[pm_body:pm_end] + '\n' + state.rstrip('\n') + s[pm_end:]
print('pinmux subnodes:', len(kept), 'of', len(subs))

# 2) GPC DMA + SPI controllers (root level)
gpcdma = '''
	dma-controller@2600000 {
		compatible = "nvidia,tegra186-gpcdma";
		reg = <0x00 0x2600000 0x00 0x210000>;
		resets = <0x02 0x46>;
		reset-names = "gpcdma";
		interrupts = <%s>;
		#dma-cells = <0x01>;
		iommus = <0x05 0x20>;
		dma-coherent;
		dma-channel-mask = <0xfffffffe>;
		status = "okay";
		phandle = <0x40000>;
	};
''' % ' '.join('0x00 0x%x 0x04' % k for k in range(0x4b, 0x6b))
def spi(addr, irq, clk, rst, req, parent2, parent2id, taps):
    cd = '\n\t\t\t\tnvidia,enable-hw-based-cs;' + (taps and '\n\t\t\t\tnvidia,rx-clk-tap-delay = <0x08>;\n\t\t\t\tnvidia,tx-clk-tap-delay = <0x16>;' or '')
    kids = ''.join('''
		spi@%d {
			compatible = "tegra-spidev";
			reg = <0x%02x>;
			spi-max-frequency = <0x1f78a40>;

			controller-data {%s
			};
		};
''' % (n, n, cd) for n in (0, 1))
    return '''
	spi@%x {
		compatible = "nvidia,tegra186-spi";
		reg = <0x00 0x%x 0x00 0x10000>;
		interrupts = <0x00 0x%x 0x04>;
		#address-cells = <0x01>;
		#size-cells = <0x00>;
		iommus = <0x05 0x20>;
		dmas = <0x40000 0x%x 0x40000 0x%x>;
		dma-names = "rx", "tx";
		nvidia,clk-parents = "pll_p", "%s";
		clocks = <0x02 0x%x 0x02 0x10d 0x02 0x%x>;
		clock-names = "spi", "pll_p", "%s";
		resets = <0x02 0x%x>;
		reset-names = "spi";
		status = "okay";
%s	};
''' % (addr, addr, irq, req, req, parent2, clk, parent2id, parent2, rst, kids)
nodes = gpcdma + spi(0x3210000, 0x24, 0x31, 0x28, 0x0f, 'clk_m', 0x261, True) + spi(0xc260000, 0x25, 0xde, 0x29, 0x10, 'osc', 0x264, False)
root_end = s.rstrip().rfind('};')
s = s[:root_end] + nodes + s[root_end:]
# 3) aliases spi0/spi1 (spidev0.x = SPI1, spidev1.x = SPI2 like stock)
a = s.index('\taliases {')
a = s.index('\n', a) + 1
s = s[:a] + '\t\tspi0 = "/spi@3210000";\n\t\tspi1 = "/spi@c260000";\n' + s[a:]
open(sys.argv[3], 'w').write(s)
print('ok')
