"""Export the housing parts to STL, check fits against the board model, and render pictures. Needs OpenSCAD."""
import pathlib, re, shutil, subprocess, sys
here = pathlib.Path(__file__).parent
subprocess.run([sys.executable, here/'export_board.py'], check=True, stdout=subprocess.DEVNULL)
exe = shutil.which('openscad') or next(str(p) for p in pathlib.Path('C:/Program Files').glob('OpenSCAD*/openscad.com'))
def scad(out, part, *a):
    r = subprocess.run([exe, '--backend=manifold', '-o', str(out), '-D', f'part="{part}"', *a, str(here/'housing.scad')], capture_output=True, text=True, encoding='utf8', errors='replace')
    assert 'ERROR' not in r.stderr and 'WARNING' not in r.stderr, r.stderr
    return r
def volume(stl):
    v = [tuple(map(float, m)) for m in re.findall(r'vertex (\S+) (\S+) (\S+)', stl.read_text())]
    return abs(sum(a[0]*(b[1]*c[2]-b[2]*c[1]) - a[1]*(b[0]*c[2]-b[2]*c[0]) + a[2]*(b[0]*c[1]-b[1]*c[0]) for a, b, c in zip(v[::3], v[1::3], v[2::3])))/6
tmp = here/'_check.stl'; ok = True
for c in re.findall(r'part == "((?:check|hold)_\w+)"', (here/'housing.scad').read_text(encoding='utf8')):
    tmp.unlink(missing_ok=True); r = scad(tmp, c, '--export-format', 'asciistl')
    vol = volume(tmp) if tmp.exists() else 0.0
    good = vol > 0.5 if c.startswith('hold') else vol < 0.01
    ok &= good; print(f'{"ok  " if good else "FAIL"} {c}: {vol:.3f} mm3')
tmp.unlink(missing_ok=True)
for p in ('base', 'stacker', 'cap'):
    f = here/f'{p}.stl'; r = scad(f, p, '--export-format', 'binstl'); print('wrote', f.name, *[l.strip() for l in r.stderr.splitlines() if 'Status' in l or 'Genus' in l])
cams = {'stack': '36,31,10,62,0,325,260', 'exploded': '36,31,60,70,0,215,480'}
for p, c in cams.items(): scad(here/f'{p}.png', p, f'--camera={c}', '--imgsize=1200,900', '--render', '--colorscheme=Tomorrow')
sys.exit(not ok)
