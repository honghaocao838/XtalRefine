"""Assemble the GPU-only sources on top of the selected Linux platform."""
import argparse
from pathlib import Path
import shutil
import subprocess
import sys

here = Path(__file__).resolve().parent
gpu = here.parent
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("arch", choices=("x64", "arm64"))
parser.add_argument("out", type=Path)
args = parser.parse_args()
out = args.out.resolve()
arm = args.arch == "arm64"
subprocess.run([sys.executable, gpu.parent/"source/prepare.py",
                "linux-arm64" if arm else "x64", out], check=True)
for path in (gpu/"engine").glob("*.cs"):
    if arm and path.name in ("LinuxCuda.cs", "StudyPackage.cs"):
        # Keep AArch64 driver paths, JetPack handling and the SBSA library URL.
        continue
    text = path.read_text()
    if arm:
        text = text.replace("80,86,89,90,100,103,120", "80,86,87,89,90,100,103,120,121")
        text = text.replace("80|86|89|90|100|103|120", "80|86|87|89|90|100|103|120|121")
        text = text.replace("capability==103?9", "capability==103||capability==121?9")
        text = text.replace("+gpu.3.3.5\"", "+gpu.3.3.5.arm64\"")
        text = text.replace('+" x64 portable"', '+" ARM64 portable"')
    (out/"src"/path.name).write_text(text)
shutil.copyfile(gpu/"windows/src/bridge/LICENSE.txt", out/"LICENSE.txt")
shutil.copyfile(here/"README.md", out/"platform/PACKAGE.md")
pack = out/"platform/pack.py"
pack.write_text(pack.read_text().replace("XtalRefine-portable-3.1-", "XtalRefine-GPU-3.3.5-"))
