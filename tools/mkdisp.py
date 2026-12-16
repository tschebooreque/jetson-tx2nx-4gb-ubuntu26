# Make tx2nx-u26-emmc-display.dts from tx2nx-u26-emmc-video.dts:
# PCIe on; mainline display nodes (display-hub, sor, dpaux) replaced by
# R32.7.6-style tegradc nodes for R35's nvdisplay driver (T186): head0 -> sor1 HDMI.
import re, sys
src, dst = sys.argv[1], sys.argv[2]
s = open(src).read()

def node_span(s, header):
    i = s.index(header)
    j = s.index("{", i); depth = 0; k = j
    while True:
        c = s[k]
        if c == "{": depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0: break
        k += 1
    end = s.index(";", k) + 1
    # include leading tabs and trailing newline
    ls = s.rindex("\n", 0, i) + 1
    return ls, end + 1

def delete(s, header):
    a, b = node_span(s, header)
    return s[:a] + s[b:]

# PCIe on
a, b = node_span(s, "\tpcie@10003000 {")
blk = s[a:b]
blk2 = blk.replace('\t\tstatus = "disabled";\n', '\t\tstatus = "okay";\n', 1)
assert blk2 != blk
s = s[:a] + blk2 + s[b:]

for h in ["\t\tdpaux@15040000 {", "\t\tdisplay-hub@15200000 {", "\t\tsor@15540000 {",
          "\t\tsor@15580000 {", "\t\tdpaux@155c0000 {"]:
    s = delete(s, h)

# DDC buses: no pinctrl (tegradc dpaux muxes the pads, as in R32)
for h, ph in [("\ti2c@3190000 {", "0x0a"), ("\ti2c@31b0000 {", "0x0c")]:
    a, b = node_span(s, h)
    blk = s[a:b]
    blk2 = re.sub(r'\t\tpinctrl-names = "default", "idle";\n\t\tpinctrl-0 = <0x0[ac]>;\n\t\tpinctrl-1 = <0x0[bd]>;\n', '', blk)
    assert blk2 != blk, h
    s = s[:a] + blk2 + s[b:]

BPMP = "0x02"
def c(*ids): return " ".join(f"{BPMP} {i}" for i in ids)
new = f'''
		display-hub@15200000 {{
			compatible = "nvidia,tegra186-display", "simple-bus";
			reg = <0x15200000 0x40000>;
			nvidia,valid_heads = <0x01>;
			nvidia,disp_imp_table = <0x86>;
			#address-cells = <0x01>;
			#size-cells = <0x01>;
			ranges = <0x15200000 0x15200000 0x40000>;

			display@15200000 {{
				compatible = "nvidia,tegra186-dc";
				reg = <0x15200000 0x10000>;
				interrupts = <0x00 0x99 0x04>;
				win-mask = <0x07>;
				iommus = <0x05 0x09>;
				interconnects = <0x03 0x92 0x04 0x03 0xa1 0x04>;
				interconnect-names = "dma-mem", "dma-mem";
				nvidia,dc-ctrlnum = <0x00>;
				nvidia,cmu-enable = <0x01>;
				nvidia,bpmp = <{BPMP}>;
				clocks = <{c("0x9c","0x9e","0x9b","0x9f","0xa0","0x9d","0x206","0x207","0x210","0x10d","0x10b","0x3a")}>;
				clock-names = "nvdisplay_disp", "nvdisplayhub", "nvdisplay_p0", "nvdisplay_p1", "nvdisplay_p2", "nvdisp_dsc", "pll_d", "plld2", "plld3", "pllp_display", "pll_d_out1", "disp1_emc";
				resets = <{c("0x5c","0x5d","0x5e","0x5f","0x60","0x61","0x62","0x59")}>;
				reset-names = "misc", "wgrp0", "wgrp1", "wgrp2", "wgrp3", "wgrp4", "wgrp5", "head0";
				power-domains = <{BPMP} 0x02 {BPMP} 0x03 {BPMP} 0x04 {BPMP} 0x02 {BPMP} 0x02>;
				power-domain-names = "disa", "disb", "disc", "sor", "dpaux";
				nvidia,dc-flags = <0x01>;
				nvidia,emc-clk-rate = <0x11e1a300>;
				nvidia,fb-bpp = <0x20>;
				nvidia,fb-flags = <0x01>;
				nvidia,fb-win = <0x00>;
				nvidia,dc-connector = <0x81>;
				fb_reserved = <0x85>;
				iommu-direct-regions = <0x85>;
				disable-seamless = <0x01>;
				avdd_hdmi-supply = <0x28>;
				avdd_hdmi_pll-supply = <0x14>;
				vdd_hdmi_5v0-supply = <0x2b>;
				status = "okay";
				phandle = <0x80>;
			}};
		}};

		sor1 {{
			compatible = "nvidia,tegra186-sor1";
			reg = <0x15580000 0x40000>;
			interrupts = <0x00 0x9e 0x04>;
			nvidia,sor-ctrlnum = <0x01>;
			nvidia,dpaux = <0x83>;
			nvidia,xbar-ctrl = <0x00 0x01 0x02 0x03 0x04>;
			clocks = <{c("0x5d","0x27","0x268","0x129","0x20b","0x10d","0x88","0x66","0x58","0x62")}>;
			clock-names = "sor1_ref", "sor_safe", "sor1_pad_clkout", "sor1", "pll_dp", "pllp_out0", "maud", "hda", "hda2codec_2x", "hda2hdmi";
			resets = <{c("0x6c","0x0f","0x10","0x11")}>;
			reset-names = "sor1", "hda_rst", "hda2codec_2x_rst", "hda2hdmi_rst";
			nvidia,ddc-i2c-bus = <0x2c>;
			nvidia,active-panel = <0x82>;
			nvidia,hpd-gpio = <0x1a 0x79 0x01>;
			status = "okay";
			phandle = <0x81>;

			hdmi-display {{
				compatible = "hdmi,display";
				status = "okay";
				generic-infoframe-type = <0x87>;
				phandle = <0x82>;

				disp-default-out {{
					nvidia,out-type = <0x01>;
					nvidia,out-flags = <0x02>;
					nvidia,out-parent-clk = "plld2";
					nvidia,out-align = <0x00>;
					nvidia,out-order = <0x00>;
					nvidia,out-xres = <0x1000>;
					nvidia,out-yres = <0x870>;
				}};
			}};

			dp-display {{
				compatible = "dp, display";
				status = "disabled";
			}};

			prod-settings {{
				#prod-cells = <0x03>;
				prod_list_hdmi_soc = "prod_c_hdmi_0m_54m", "prod_c_hdmi_54m_111m", "prod_c_hdmi_111m_223m", "prod_c_hdmi_223m_300m", "prod_c_hdmi_300m_600m";

				prod_c_hdmi_0m_54m {{
					prod = <0x138 0xffffffff 0x333a3a3a 0x148 0xffffffff 0x00 0x58c 0xf0f0f00 0x5050000 0x590 0xf01f00 0x301f00 0x598 0xff000ff0 0x38000440 0x5a0 0x40ff00 0x00 0x5a8 0xff000000 0x54000000>;
				}};

				prod_c_hdmi_54m_111m {{
					prod = <0x138 0xffffffff 0x333a3a3a 0x148 0xffffffff 0x00 0x58c 0xf0f0f00 0x5050100 0x590 0xf01f00 0x301f00 0x598 0xff000ff0 0x38000440 0x5a0 0x40ff00 0x400000 0x5a8 0xff000000 0x44000000>;
				}};

				prod_c_hdmi_111m_223m {{
					prod = <0x138 0xffffffff 0x373a3a3a 0x148 0xffffffff 0x00 0x58c 0xf0f0f00 0x5050300 0x590 0xf01f00 0x301f00 0x598 0xff000ff0 0x38000440 0x5a0 0x40ff00 0x400000 0x5a8 0xff000000 0x34000000>;
				}};

				prod_c_hdmi_223m_300m {{
					prod = <0x138 0xffffffff 0x333d3d3d 0x148 0xffffffff 0x00 0x58c 0xf0f0f00 0x5050300 0x590 0xf01f00 0x301f00 0x598 0xff000ff0 0x38000440 0x5a0 0x40ff00 0x404000 0x5a8 0xff000000 0x34000000>;
				}};

				prod_c_hdmi_300m_600m {{
					prod = <0x138 0xffffffff 0x333d3d3d 0x148 0xffffffff 0x00 0x58c 0xf0f0f00 0x5050300 0x590 0xf01f00 0x301900 0x598 0xff000ff0 0x38000440 0x5a0 0x40ff00 0x406000 0x5a8 0xff000000 0x34000000>;
				}};
			}};
		}};

		dpaux@155c0000 {{
			compatible = "nvidia,tegra186-dpaux";
			reg = <0x155c0000 0x40000>;
			interrupts = <0x00 0x9f 0x04>;
			nvidia,dpaux-ctrlnum = <0x00>;
			clocks = <{c("0x60")}>;
			clock-names = "dpaux";
			resets = <{c("0x05")}>;
			reset-names = "dpaux";
			status = "okay";
			phandle = <0x84>;

			prod-settings {{
				#prod-cells = <0x03>;

				prod_c_dpaux_dp {{
					prod = <0x124 0x37fe 0x24c2>;
				}};

				prod_c_dpaux_hdmi {{
					prod = <0x124 0x700 0x400>;
				}};
			}};
		}};

		dpaux@15040000 {{
			compatible = "nvidia,tegra186-dpaux1";
			reg = <0x15040000 0x40000>;
			interrupts = <0x00 0xa0 0x04>;
			nvidia,dpaux-ctrlnum = <0x01>;
			clocks = <{c("0x5f")}>;
			clock-names = "dpaux1";
			resets = <{c("0x7c")}>;
			reset-names = "dpaux1";
			status = "okay";
			phandle = <0x83>;

			prod-settings {{
				#prod-cells = <0x03>;

				prod_c_dpaux_dp {{
					prod = <0x124 0x37fe 0x24c2>;
				}};

				prod_c_dpaux_hdmi {{
					prod = <0x124 0x700 0x400>;
				}};
			}};
		}};
'''
# R32.7.6 T186 IMP table (from tegra186-p3636-0001-p3509-0000-a01.dtb), phandle 0x86
import os
new = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "r32-disp-imp-table.dtsi")).read() + new
# insert before vic@15340000 inside host1x
anchor = "\t\tvic@15340000 {"
assert s.count(anchor) == 1
i = s.rindex("\n", 0, s.index(anchor)) + 1
s = s[:i] + new.lstrip("\n") + "\n" + s[i:]
# fb carveout as in R32 (CBoot fills it when it leaves a splash running)
rm = """	reserved-memory {
		#address-cells = <0x02>;
		#size-cells = <0x02>;
		ranges;

		fb0_carveout {
			reg = <0x00 0x00 0x00 0x00 0x00 0x00 0x00 0x00>;
			reg-names = "surface", "lut";
			no-map;
			phandle = <0x85>;
		};
	};

"""
rm += """	bwmgr {
		compatible = "nvidia,bwmgr";
		clocks = <0x02 0x3a>;
		clock-names = "emc";
		nvidia,bpmp = <0x02>;
		status = "okay";
	};

"""
assert "reserved-memory" not in s
a = s.index("\tmisc@100000 {")
s = s[:a] + rm + s[a:]
open(dst, "w").write(s)
print("ok")
