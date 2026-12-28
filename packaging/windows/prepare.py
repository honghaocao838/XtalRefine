"""Prepare GPU source or stage the release-specific installer."""
from pathlib import Path
import hashlib, shutil, subprocess, sys, zipfile

here = Path(__file__).resolve().parent
repo = here.parents[1]
bridge = repo / 'integrations/olex2'
if len(sys.argv) not in (2, 4):
    sys.exit("Usage: prepare.py OUT [SETUP_EXE REBUILT_DLL]")
out = Path(sys.argv[1]).resolve()
if len(sys.argv) == 2:
    subprocess.run([sys.executable, repo/'src/platform/prepare.py', 'x64', out], check=True)
    for f in (repo/'src/gpu').glob('*.cs'):
        shutil.copyfile(f, out/'src'/f.name)
    shutil.copyfile(bridge/'LICENSE.txt', out/'LICENSE.txt')
    sys.exit(0)

def checked(path, digest):
    data = Path(path).read_bytes()
    if hashlib.sha256(data).hexdigest() != digest:
        sys.exit('Use the published 1.0.3 base setup and the checked next-build DLL.')
    return data

setup = checked(sys.argv[2], (here/'SHA256SUMS.txt').read_text()[:64])
dll = checked(sys.argv[3], 'f433bbf2d7edc8c9572b3d230ce9396c0f524f21b04623313c905b9ef36958cc')
start = setup.index(b'PK\x03\x04')
digest = '6580e6e3b6b011ca5bf300742a7e404012759449c982ac76566c5d9ed8dc22ee'
size = 46732222
while hashlib.sha256(setup[start:start+size]).hexdigest() != digest:
    start = setup.index(b'PK\x03\x04', start+1)
stage = out/'installer'
shutil.copytree(here/'src', stage/'src')
shutil.copytree(bridge, stage/'src/bridge', ignore=shutil.ignore_patterns('__pycache__', '*.pyc'))
(stage/'engine.zip').write_bytes(setup[start:start+size])
with zipfile.ZipFile(stage/'engine.zip') as archive:
    (stage/'src/XtrProbe.exe').write_bytes(archive.read('XtrProbe.exe'))
(stage/'src/prefix.bin').write_bytes(dll[:1300620])
(stage/'src/suffix.bin').write_bytes(dll[52300620:])
