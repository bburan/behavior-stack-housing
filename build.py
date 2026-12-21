"""Export the housing parts to STL, check fits against the board models, and render pictures. Needs OpenSCAD."""
import pathlib, re, shutil, subprocess, sys
here = pathlib.Path(__file__).parent
subprocess.run([sys.executable, here/'export_board.py'], check=True, stdout=subprocess.DEVNULL)
exe = shutil.which('openscad') or next(str(p) for p in pathlib.Path('C:/Program Files').glob('OpenSCAD*/openscad.com'))

# The power box is always at the bottom; any other box can sit on it or on each other.
TOP = ['strobe']                                       # boxes that can sit above the power box
STACKERS = [(b, a) for b in ['power'] + TOP for a in TOP]
CAPS = ['power'] + TOP

def scad(out, part, *a, **v):
    d = [x for k, s in v.items() for x in ('-D', f'{k}="{s}"')]
    r = subprocess.run([exe, '--backend=manifold', '-o', str(out), '-D', f'part="{part}"', *d, *a, str(here/'housing.scad')],
                       capture_output=True, text=True, encoding='utf8', errors='replace')
    assert 'ERROR' not in r.stderr and 'WARNING' not in r.stderr, r.stderr
    return r
def volume(stl):
    v = [tuple(map(float, m)) for m in re.findall(r'vertex (\S+) (\S+) (\S+)', stl.read_text())]
    return abs(sum(a[0]*(b[1]*c[2]-b[2]*c[1]) - a[1]*(b[0]*c[2]-b[2]*c[0]) + a[2]*(b[0]*c[1]-b[1]*c[0]) for a, b, c in zip(v[::3], v[1::3], v[2::3])))/6

checks = [('check_board_base', {})]
for b, a in STACKERS:
    checks += [(c, {'below': b, 'above': a}) for c in ('check_board_stacker', 'check_stacker_on', 'check_boards', 'check_stacker_cap', 'hold_cap')]
    if b == 'power': checks += [(c, {'below': b, 'above': a}) for c in ('check_base_stacker', 'hold_stacker')]
for b in CAPS:
    checks += [(c, {'below': b}) for c in ('check_board_cap', 'hold_board')]
    if b == 'power': checks += [('check_base_cap', {'below': b})]

tmp = here/'_check.stl'; ok = True
for c, v in checks:
    tmp.unlink(missing_ok=True); scad(tmp, c, '--export-format', 'asciistl', **v)
    vol = volume(tmp) if tmp.exists() else 0.0
    good = vol > 0.5 if c.startswith('hold') else vol < 0.01
    ok &= good; print(f'{"ok  " if good else "FAIL"} {c} {" ".join(v.values())}: {vol:.3f} mm3')
tmp.unlink(missing_ok=True)

stl = here/'stl'; stl.mkdir(exist_ok=True)
for f in stl.glob('*.stl'): f.unlink()
parts = [('base', 'base', {})] + [(f'stacker_{b}_{a}', 'stacker', {'below': b, 'above': a}) for b, a in STACKERS] \
      + [(f'cap_{b}', 'cap', {'below': b}) for b in CAPS]
for name, p, v in parts:
    r = scad(stl/f'{name}.stl', p, '--export-format', 'binstl', **v)
    print('wrote', f'stl/{name}.stl', *[l.strip() for l in r.stderr.splitlines() if 'Genus' in l])
cams = {'stack': '36,31,10,62,0,325,260', 'exploded': '36,31,60,70,0,215,480'}
for p, c in cams.items(): scad(here/f'{p}.png', p, f'--camera={c}', '--imgsize=1200,900', '--render', '--colorscheme=Tomorrow')
sys.exit(not ok)
