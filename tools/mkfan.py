# Make tx2nx-u26-emmc-fan-f1.dts from tx2nx-u26-emmc-display-d11.dts (dtc -O dts output):
#  - PWM4 controller (pwm@c340000) and the fan tachometer (tachometer@39c0000) as in R32 stock,
#  - pwm-fan (hwmon pwm1, cooling device, levels of the stock "quiet" profile),
#  - active trips 45/55/65/75 C on a57, denver and gpu zones mapped to the fan, 2 s polling,
#  - I2C bus numbers as in stock L4T R32 (module EEPROM on bus 7, 40-pin I2C on buses 0 and 1).
import re, sys
src, dst = sys.argv[1], sys.argv[2]
s = open(src).read()
PWM, FAN = 0xf000, 0xf001
BPMP = 0x02

def node_span(s, header, start=0):
    i = s.index(header, start)
    j = s.index("{", i); depth = 0; k = j
    while True:
        c = s[k]
        if c == "{": depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0: break
        k += 1
    end = s.index(";", k) + 1
    ls = s.rindex("\n", 0, i) + 1
    return ls, end + 1

assert re.search(r"phandle = <0x0?2>;", s[s.index("\tbpmp {"):s.index("\tbpmp {")+400])
for p in (PWM, FAN):
    assert "phandle = <0x%x>;" % p not in s

# 1. PWM4 controller
old = '\tpwm@c340000 {\n\t\tstatus = "okay";\n\t};\n'
assert s.count(old) == 1
s = s.replace(old, '''\tpwm@c340000 {
\t\tcompatible = "nvidia,tegra186-pwm";
\t\treg = <0x00 0xc340000 0x00 0x10000>;
\t\tclocks = <0x%x 0xe1>;
\t\tclock-names = "pwm";
\t\tresets = <0x%x 0x66>;
\t\treset-names = "pwm";
\t\t#pwm-cells = <0x02>;
\t\tstatus = "okay";
\t\tphandle = <0x%x>;
\t};

\ttachometer@39c0000 {
\t\tcompatible = "nvidia,pwm-tegra186-tachometer";
\t\treg = <0x00 0x39c0000 0x00 0x10>;
\t\t#pwm-cells = <0x02>;
\t\tclocks = <0x%x 0xa6>;
\t\tclock-names = "tach";
\t\tresets = <0x%x 0x6d>;
\t\treset-names = "tach";
\t\tpulse-per-rev = <0x02>;
\t\tcapture-window-length = <0x08>;
\t\tstatus = "okay";
\t};

\tpwm-fan {
\t\tcompatible = "pwm-fan";
\t\tpwms = <0x%x 0x00 0xb116>;
\t\tcooling-levels = <0x00 0x82 0xa0 0xc8 0xff>;
\t\t#cooling-cells = <0x02>;
\t\tstatus = "okay";
\t\tphandle = <0x%x>;
\t};
''' % (BPMP, BPMP, PWM, BPMP, BPMP, PWM, FAN))

# 2. thermal zones: active trips + cooling maps
temps = [45000, 55000, 65000, 75000]
ph = 0xf010
for zone in ("a57", "denver", "gpu"):
    a, b = node_span(s, "\t\t%s {" % zone, s.index("thermal-zones {"))
    blk = s[a:b]
    blk = re.sub(r"polling-delay = <0x0+>;", "polling-delay = <0x7d0>;", blk, count=1)
    trips = ""; maps = ""
    for n, t in enumerate(temps):
        trips += "\n\t\t\t\tfan%d {\n\t\t\t\t\ttemperature = <0x%x>;\n\t\t\t\t\thysteresis = <0x1388>;\n\t\t\t\t\ttype = \"active\";\n\t\t\t\t\tphandle = <0x%x>;\n\t\t\t\t};\n" % (n, t, ph + n)
        maps += "\n\t\t\t\tfan%d {\n\t\t\t\t\ttrip = <0x%x>;\n\t\t\t\t\tcooling-device = <0x%x 0x%x 0x%x>;\n\t\t\t\t};\n" % (n, ph + n, FAN, n + 1, n + 1)
    assert blk.count("\t\t\ttrips {\n") == 1 and blk.count("\t\t\tcooling-maps {\n") == 1
    blk = blk.replace("\t\t\ttrips {\n", "\t\t\ttrips {\n" + trips, 1)
    blk = blk.replace("\t\t\tcooling-maps {\n", "\t\t\tcooling-maps {\n" + maps, 1)
    s = s[:a] + blk + s[b:]
    ph += 0x10

# 3. I2C aliases as in R32
a, b = node_span(s, "\taliases {")
blk = s[a:b]
blk = re.sub(r"\t\ti2c\d+ = \"[^\"]+\";\n", "", blk)
new = ['/i2c@3160000', '/i2c@c240000', '/i2c@3180000', '/i2c@3190000', '/bpmp/i2c',
       '/i2c@31b0000', '/i2c@31c0000', '/i2c@c250000', '/i2c@31e0000']
add = "".join('\t\ti2c%d = "%s";\n' % (i, p) for i, p in enumerate(new))
blk = blk.replace("\taliases {\n", "\taliases {\n" + add, 1)
s = s[:a] + blk + s[b:]
open(dst, "w").write(s)
print("ok")
