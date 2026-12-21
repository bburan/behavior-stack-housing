"""Write boards.scad (outline, holes, edge parts, tall parts, snap-arm places) from the KiCad boards, so the housing has
no retyped positions."""
import math, re, pathlib
here = pathlib.Path(__file__).parent
root = here.parent
PCB = 1.6
ARM_HALF = 4.0 + 0.3           # half width of an arm window (arm_w/2 + 0.3 in housing.scad)
DEFAULT_ARMS = [['left', 55.0], ['left', 5.0], ['right', 55.0], ['right', 14.0]]
# name, board file, connectors whose wall opening stays closed (with the reason), snap arms at the joint just above
# this board (they rise into the part that carries this board's openings)
BOARDS = [
    ('power', root/'stack_power'/'stack_power.kicad_pcb', {}, DEFAULT_ARMS),
    # The strobe box always sits on the power box, which feeds +5V and drives STB_BUS. A 5 V adapter in its own jack
    # would fight both, so the housing does not give that jack an opening.
    ('strobe', root/'IR_sensor_strobe'/'IR sensor strobe'/'IR sensor strobe.kicad_pcb', {'J4': 'powered by the stack'},
     DEFAULT_ARMS),
    # The output plugs fill the left wall, so two arms go to the front and rear corners instead.
    ('relay', root/'stack_relay'/'stack_relay.kicad_pcb', {}, [['front', 6.5], ['rear', 8.0], ['right', 55.0], ['right', 14.0]]),
]
TYPES = {'SHOUHAN_PJ-320': 'audio', 'CUI_SJ-3524': 'strobe', 'BarrelJack_XUNPU': 'power', 'PinSocket_2x20': 'header',
         'Term_Kefa_KF2EDGR': 'terminal', 'SW_Toggle_YuenFung': 'toggle', 'LED_LiteOn_LTST-S270KRKT_SideLooking': 'led'}
# (type, footprint rotation) -> the edge the part faces
SIDE = {('audio', 0): 'rear', ('audio', 180): 'front', ('strobe', 90): 'left', ('power', 270): 'left', ('power', -90): 'left',
        ('terminal', -90): 'left', ('terminal', 270): 'left', ('toggle', 0): 'front', ('led', 0): 'front'}
# half width of each opening along the wall, including the cut in the hold-down tabs (housing.scad)
OPEN_HALF = {'audio': 5.2, 'strobe': 5.25, 'power': 6.2, 'terminal': 6.3, 'toggle': 3.5, 'led': 2.3}
HEADER = {'C35165': (11.1, 11.2), 'C2977589': (3.2, 8.5)}   # header by LCSC number: (pin length below the board, body height)
SHORT = {'5V IN': '5V DC', '12-28V IN': '12-28V', 'STROBE OUT': 'STB OUT'}
num = r'(-?[\d.]+)'

def label(kind, ref, val):
    if kind == 'led': return ''
    if kind == 'toggle': return 'CH ' + ref[2:]
    if val.startswith('OUTPUT'): return 'OUT ' + val.split()[-1]
    if val.startswith('SENSOR'): return 'SEN ' + val.split()[-1]
    return SHORT.get(val, val)

def tall_parts(fp, ref, box):
    """Solid blocks for the fit checks: [x0, x1, y0, y1, z0, z1, ref], z from the board top. box(lx0, lx1, ly0, ly1)
    maps a rectangle in footprint coordinates to the board."""
    if fp.startswith('DCDC_YLPTEC_URB24xxYMD'):          # 25.4 mm square, 11 mm tall; pins assumed 4.5 mm below (MEASURE)
        return [box(-12.7, 12.7, -12.7, 12.7) + [0, 11.0], box(-10.2, 10.2, -10.2, 10.2) + [-PCB - 4.5, -PCB]]
    if fp.startswith('CP_Elec_6.3x7.7'):
        return [box(-3.3, 3.3, -3.3, 3.3) + [0, 7.7]]
    if fp.startswith('Term_Kefa_KF2EDGR'):              # socket 11.5 wide, 7.0 tall; pins 3.7 below the body
        return [box(-2.25, 9.25, -1.1, 8.1) + [0, 7.0], box(-0.8, 7.8, -0.8, 0.8) + [-PCB - 2.1, -PCB]]
    if fp.startswith('SW_Toggle_YuenFung'):             # body 8 wide, 13.1 tall, 12.7 deep; pins assumed 2.5 mm below (MEASURE)
        return [box(-4.0, 4.0, -12.7, 0) + [0, 13.1], box(-3.3, 3.3, -1.2, 0) + [0, 13.1],
                box(-0.8, 0.8, -21.1, -11.9) + [-PCB - 2.5, -PCB], box(-3.3, 3.3, -0.8, 0.8) + [-PCB - 2.5, -PCB]]
    if fp.startswith('LED_LiteOn_LTST-S270KRKT'):
        return [box(-0.9, 0.9, -0.6, 0.6) + [0, 0.6]]
    return []

def export(name, path, closed, arms):
    s = path.read_text(encoding='utf8')
    edges = [b for b in re.findall(r'\n\t\(gr_\w+.*?\n\t\)', s, re.S) if 'Edge.Cuts' in b]
    assert len(edges) == 1 and 'gr_rect' in edges[0], f'{name}: expected a plain rectangular outline'
    x0, y0 = map(float, re.search(rf'\(start {num} {num}\)', edges[0]).groups())
    x1, y1 = map(float, re.search(rf'\(end {num} {num}\)', edges[0]).groups())
    W, H = x1 - x0, y1 - y0
    jacks, holes, tall, header = [], [], [], None
    for b in re.split(r'\n\t\(footprint ', s)[1:]:
        fp = b.split('"')[1].split(':')[-1]
        ref = re.search(r'"Reference" "([^"]+)"', b)[1]; val = re.search(r'"Value" "([^"]*)"', b)[1]
        X, Y, r = re.search(rf'\n\t\t\(at {num} {num}(?: {num})?\)', b).groups()
        X, Y, r = float(X), float(Y), float(r or 0)
        a = math.radians(r)
        # footprint point -> housing frame (y up, origin at the front left corner)
        to = lambda px, py: (X + px*math.cos(a) + py*math.sin(a) - x0, H - (Y - px*math.sin(a) + py*math.cos(a) - y0))
        def box(lx0, lx1, ly0, ly1):
            p = [to(u, v) for u in (lx0, lx1) for v in (ly0, ly1)]
            return [min(q[0] for q in p), max(q[0] for q in p), min(q[1] for q in p), max(q[1] for q in p)]
        x, y = to(0, 0)
        if ref[0] == 'H': holes.append([x, y])
        tall += [t + [ref] for t in tall_parts(fp, ref, box)]
        kind = next((v for k, v in TYPES.items() if k in fp), None)
        if not kind:
            assert not (ref.startswith('J') and not ref.startswith('JP')), f'{name} {ref}: unknown connector {fp}'
            continue
        if kind == 'header':
            lcsc = re.search(r'"LCSC" "([^"]*)"', b)[1]
            assert r == 0 and lcsc in HEADER, f'{name} {ref}: header rotated or unknown part {lcsc}'
            header = [x, y, *HEADER[lcsc]]; continue
        if kind == 'terminal': x, y = to(3.5, 0)          # middle of the three pins
        side = SIDE[(kind, r)]
        d = {'left': x, 'right': W - x, 'front': y, 'rear': H - y}
        assert d[side] < 15, f'{name} {ref} is not at the {side} edge'
        jacks.append([kind, side, x if side in ('front', 'rear') else y, label(kind, ref, val), ref, 0 if ref in closed else 1])
    assert header, f'{name}: no stacking header'
    assert not set(closed) - {j[4] for j in jacks}, f'{name}: closed connector not found'
    # snap-arm windows must keep at least 1 mm of wall to every opening in the part above this joint
    for side, pos in arms:
        for j in jacks:
            if j[5] and j[1] == side:
                assert abs(j[2] - pos) >= ARM_HALF + OPEN_HALF[j[0]] + 1.0, f'{name}: arm at {side} {pos} hits {j[4]}'
    return W, H, [name, header, holes, jacks, tall, arms]

out = [export(*b) for b in BOARDS]
assert len({(W, H) for W, H, _ in out}) == 1, 'all boards must share one outline'
assert len({tuple(b[1][:2]) for _, _, b in out}) == 1, 'all boards must have the header in the same place'
q = lambda v: '"%s"' % v if isinstance(v, str) else ('%.3f' % v if isinstance(v, float) else str(v))
row = lambda a: '[' + ', '.join(row(v) if isinstance(v, list) else q(v) for v in a) + ']'
text = ('// Generated by export_board.py from the KiCad boards. Do not edit.\n'
        f'W = {out[0][0]:.3f}; H = {out[0][1]:.3f};\n'
        f'default_arms = {row(DEFAULT_ARMS)};\n'
        '// [name, [header pin 1 x, y, pins below, body height], holes,\n'
        '//  jacks: [type, edge, position along the edge, label, reference, wall opening],\n'
        '//  tall parts: [x0, x1, y0, y1, z0, z1, reference] (z from the board top),\n'
        '//  snap arms at the joint above this board: [edge, position]]\n'
        'boards = [\n' + ',\n'.join('  ' + row(b) for _, _, b in out) + '\n];\n')
(here/'boards.scad').write_text(text, encoding='utf8')
print(text)
