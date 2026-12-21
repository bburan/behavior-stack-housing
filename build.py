"""Export the housing parts to STL, check fits against the board models, and render pictures. Needs OpenSCAD."""
import pathlib, re, shutil, subprocess, sys
here = pathlib.Path(__file__).parent
subprocess.run([sys.executable, here/'export_board.py'], check=True, stdout=subprocess.DEVNULL)
exe = shutil.which('openscad') or next(str(p) for p in pathlib.Path('C:/Program Files').glob('OpenSCAD*/openscad.com'))

# Stack order: the power box, then any number of strobe boxes, then optionally one relay box; a top ring; the cap.
STACKERS = [(b, a) for b in ('power', 'strobe') for a in ('strobe', 'relay')] + [(b, 'top') for b in ('power', 'strobe', 'relay')]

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
    v = {'below': b, 'above': a}
    checks += [(c, v) for c in ('check_board_stacker', 'check_stacker_on', 'check_stacker_next', 'hold_next', 'hold_board')]
    if a != 'top': checks += [('check_boards', v)]
    if b == 'power': checks += [(c, v) for c in ('check_base_stacker', 'hold_stacker')]

tmp = here/'_check.stl'; ok = True
for c, v in checks:
    tmp.unlink(missing_ok=True); scad(tmp, c, '--export-format', 'asciistl', **v)
    vol = volume(tmp) if tmp.exists() else 0.0
    good = vol > 0.5 if c.startswith('hold') else vol < 0.01
    ok &= good; print(f'{"ok  " if good else "FAIL"} {c} {" ".join(v.values())}: {vol:.3f} mm3')
tmp.unlink(missing_ok=True)

stl = here/'stl'; stl.mkdir(exist_ok=True)
for f in stl.glob('*.stl'): f.unlink()
parts = [('base', 'base', {})] + [(f'stacker_{b}_{a}', 'stacker', {'below': b, 'above': a}) for b, a in STACKERS] + [('cap', 'cap', {})]
for name, p, v in parts:
    scad(stl/f'{name}.stl', p, '--export-format', 'binstl', **v); print('wrote', f'stl/{name}.stl')
cams = {'stack': '36,31,22,62,0,325,300', 'exploded': '36,31,105,70,0,215,820'}
for p, c in cams.items(): scad(here/f'{p}.png', p, f'--camera={c}', '--imgsize=1200,900', '--render', '--colorscheme=Tomorrow')
sys.exit(not ok)
