"""Prepare GPU source or stage the release-specific installer."""
from pathlib import Path
import hashlib, shutil, subprocess, sys, zipfile

here = Path(__file__).resolve().parent
if len(sys.argv) not in (2, 4):
    sys.exit("Usage: prepare.py OUT [SETUP_EXE REBUILT_DLL]")
out = Path(sys.argv[1]).resolve()
if len(sys.argv) == 2:
    subprocess.run([sys.executable, here.parent/'source/prepare.py', 'x64', out], check=True)
    for f in (here/'engine').glob('*.cs'):
        shutil.copyfile(f, out/'src'/f.name)
    shutil.copyfile(here/'windows/src/bridge/LICENSE.txt', out/'LICENSE.txt')
    sys.exit(0)

def checked(path, digest):
    data = Path(path).read_bytes()
    if hashlib.sha256(data).hexdigest() != digest:
        sys.exit('Use the published 3.3.4 setup and matching GPU DLL.')
    return data

setup = checked(sys.argv[2], (here/'SHA256SUMS.txt').read_text()[:64])
dll = checked(sys.argv[3], '394dee8dec11b648943c4fed5d2e14a35f08f741ef073a4051dd8389910785df')
start = setup.index(b'PK\x03\x04')
digest = '6580e6e3b6b011ca5bf300742a7e404012759449c982ac76566c5d9ed8dc22ee'
size = 46732222
while hashlib.sha256(setup[start:start+size]).hexdigest() != digest:
    start = setup.index(b'PK\x03\x04', start+1)
stage = out/'installer'
shutil.copytree(here/'windows/src', stage/'src')
(stage/'engine.zip').write_bytes(setup[start:start+size])
with zipfile.ZipFile(stage/'engine.zip') as archive:
    (stage/'src/XtrProbe.exe').write_bytes(archive.read('XtrProbe.exe'))
(stage/'src/prefix.bin').write_bytes(dll[:1300000])
(stage/'src/suffix.bin').write_bytes(dll[52300000:])
