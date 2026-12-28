"""Recreate the legacy Windows working layout for regression tests."""
import argparse
from pathlib import Path
import shutil

repo = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('out', type=Path, help='New directory, e.g. out/upstream')
out = parser.parse_args().out.resolve()
sources = {'scripts/upstream': '.', 'src/core': 'src', 'tests/upstream': 'tests',
           'data': '.', 'examples': 'examples', 'licenses': 'licenses'}
if any(out.is_relative_to(repo / folder) for folder in sources):
    parser.error('Choose an output outside the input folders.')
out.mkdir(parents=True, exist_ok=False)
for folder, dest in sources.items():
    shutil.copytree(repo / folder, out / dest, dirs_exist_ok=True,
                    ignore=shutil.ignore_patterns('__pycache__', '*.pyc'))
(out / 'scripts').mkdir()
for path in (repo / 'scripts').glob('generate_*.py'):
    shutil.copy2(path, out / 'scripts' / path.name)
for name in ('LICENSE.txt', 'CITATION.cff', 'CONTRIBUTING.md'):
    shutil.copy2(repo / name, out / name)
