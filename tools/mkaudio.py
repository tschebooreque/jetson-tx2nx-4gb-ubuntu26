#!/usr/bin/env python3
# Graft the mainline v6.12 TX2 NX audio graph (/aconnect@2900000 subtree + /sound) into our DT.
# Usage: mkaudio.py ours.dts mainline.dts out.dts   (both decompiled with dtc -I dtb -O dts)
# Phandles: ones pointing inside the grafted nodes get 0x20000 + old; ones pointing elsewhere are
# mapped by node path to the phandle of the same node in our tree (error if it does not exist).
import re, sys
ours_s, ml_s = open(sys.argv[1]).read(), open(sys.argv[2]).read()

def parse(s):
    """Return list of (path, start, end, phandle) for every node, using brace matching."""
    nodes, stack = [], []
    for m in re.finditer(r'^(\s*)([^\s;{}][^;{}]*?)\s*\{\s*$|^\s*\};\s*$', s, re.M):
        if m.group(2) is not None:
            name = m.group(2).strip()
            if name == '/':
                path = '/'
            else:
                parent = stack[-1][0] if stack else ''
                path = (parent.rstrip('/') + '/' + name)
            stack.append([path, m.start()])
        else:
            path, st = stack.pop()
            nodes.append((path, st, m.end()))
    return nodes

def node_props(s, nodes):
    """path -> dict of direct props (text)"""
    out = {}
    for path, st, en in nodes:
        body = s[st:en]
        # strip child nodes
        depth, direct, i = 0, [], body.index('{') + 1
        line_start = i
        for line in body[i:].splitlines(True):
            if depth == 0 and '=' in line and line.strip().endswith(';') and '{' not in line:
                direct.append(line)
            if line.rstrip().endswith('{'):
                depth += 1
            elif line.strip() == '};':
                depth -= 1
        props = {}
        for l in direct:
            k, v = l.strip().rstrip(';').split('=', 1)
            props[k.strip()] = v.strip()
        out[path] = props
    return out

def cells(v):
    m = re.fullmatch(r'<([^>]*)>', v.strip())
    return [int(x, 16) if x.startswith('0x') else int(x) for x in m.group(1).split()] if m else None

ml_nodes, our_nodes = parse(ml_s), parse(ours_s)
ml_props, our_props = node_props(ml_s, ml_nodes), node_props(ours_s, our_nodes)
ml_ph = {cells(p['phandle'])[0]: path for path, p in ml_props.items() if 'phandle' in p}
our_ph_by_path = {path: cells(p['phandle'])[0] for path, p in our_props.items() if 'phandle' in p}
GRAFT = ('/aconnect@2900000', '/sound')
inside = lambda path: any(path == g or path.startswith(g + '/') for g in GRAFT)

CELLS = {'clocks': '#clock-cells', 'assigned-clocks': '#clock-cells', 'assigned-clock-parents': '#clock-cells',
         'resets': '#reset-cells', 'power-domains': '#power-domain-cells', 'iommus': '#iommu-cells',
         'dmas': '#dma-cells', 'interconnects': '#interconnect-cells',
         'interrupt-parent': None, 'remote-endpoint': None, 'dais': None, 'phandle': None}
missing = set()
def mapph(old):
    path = ml_ph[old]
    if inside(path):
        return 0x20000 + old
    if path not in our_ph_by_path:
        missing.add(path); return old
    return our_ph_by_path[path]

def fix_prop(k, v):
    c = cells(v)
    if c is None: return v
    if k == 'phandle': return '<0x%x>' % (0x20000 + c[0])
    out, i = [], 0
    while i < len(c):
        ph = c[i]
        if ph == 0: out.append(0); i += 1; continue
        n = 0
        if CELLS[k]:
            n = cells(ml_props[ml_ph[ph]][CELLS[k]])[0]
        out.append(mapph(ph)); out += c[i + 1:i + 1 + n]; i += 1 + n
    return '<' + ' '.join('0x%x' % x for x in out) + '>'

def graft_text(path):
    st, en = [(s_, e_) for p_, s_, e_ in ml_nodes if p_ == path][0]
    txt = ml_s[st:en]
    def rep(m):
        k, v = m.group(2), m.group(3)
        if k in CELLS: v = fix_prop(k, v)
        return '%s%s = %s;' % (m.group(1), k, v)
    return re.sub(r'^(\s*)([#\w,.-]+) = (<[^;]*>);', rep, txt, flags=re.M)

acon, snd = graft_text('/aconnect@2900000'), graft_text('/sound')
if missing:
    sys.exit('external nodes missing in our tree: %s' % sorted(missing))
st, en = [(s_, e_) for p_, s_, e_ in our_nodes if p_ in ('/aconnect', '/aconnect@2900000')][0]
out = ours_s[:st] + acon + ours_s[en:]
out = out.replace('"/aconnect/', '"/aconnect@2900000/')
root_end = out.rstrip().rfind('};')
out = out[:root_end] + '\n' + snd + '\n' + out[root_end:]
# NVIDIA R35 tegra210-adma (adma_war on T186) needs the shared-semaphore region as reg[1], like stock R32.
old = 'compatible = "nvidia,tegra186-adma";\n\t\t\treg = <0x2930000 0x20000>;'
assert out.count(old) == 1, 'adma reg not found'
out = out.replace(old, 'compatible = "nvidia,tegra186-adma";\n\t\t\treg = <0x2930000 0x20000 0x29f0000 0x10>;')
# NVIDIA R35 graph card (5.10) needs a codec on every DAP link: like NVIDIA's tegra186-audio-graph.dtsi,
# loop each I2S/DMIC/DSPK DAP endpoint (port@1) to the module's own DUMMY DAI (port@2).
def add_dummy(out):
    n = [0]
    def fix_node(m):
        txt = m.group(0)
        pm = re.search(r'(\n(\s*)port@1 \{\n(?:.*\n)*?\s*endpoint \{\n)((?:(?!\s*\};).*\n)*?)(\s*\};\n\s*\};\n)', txt)
        if not pm or 'remote-endpoint' in pm.group(3):
            return txt
        ind = pm.group(2)
        n[0] += 1
        dap, dummy = 0x30000 + 2 * n[0], 0x30001 + 2 * n[0]
        body = pm.group(3)
        if 'phandle' in body:
            dap = int(re.search(r'phandle = <(0x[0-9a-f]+)>', body).group(1), 16)
        else:
            body += '%s\t\tphandle = <0x%x>;\n' % (ind, dap)
        body += '%s\t\tremote-endpoint = <0x%x>;\n' % (ind, dummy)
        port2 = ('\n%sport@2 {\n%s\treg = <0x02>;\n\n%s\tendpoint {\n%s\t\tremote-endpoint = <0x%x>;\n'
                 '%s\t\tphandle = <0x%x>;\n%s\t};\n%s};\n') % (ind, ind, ind, ind, dap, ind, dummy, ind, ind)
        return txt[:pm.start()] + pm.group(1) + body + pm.group(4) + port2.rstrip('\n') + '\n' + txt[pm.end():]
    out = re.sub(r'\n\t\t\t(i2s|dmic|dspk)@[0-9a-f]+ \{\n(?:.*\n)*?\t\t\t\};\n', fix_node, out)
    print('dummy DAI links added:', n[0])
    return out
out = add_dummy(out)
open(sys.argv[3], 'w').write(out)
print('ok: grafted aconnect (%d bytes) + sound (%d bytes)' % (len(acon), len(snd)))
