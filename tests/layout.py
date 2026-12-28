"""Check repository links and build assembly without downloading any tools."""
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class Layout(unittest.TestCase):
    def test_build_inputs(self):
        for entry, args in [('packaging/windows/prepare.py', []),
                            ('packaging/linux/prepare.py', ['x64']),
                            ('packaging/linux/prepare.py', ['arm64']),
                            ('scripts/prepare_upstream.py', [])]:
            with self.subTest(entry=entry, args=args), tempfile.TemporaryDirectory() as tmp:
                out = Path(tmp) / 'build'
                subprocess.run([sys.executable, ROOT / entry, *args, out], check=True)
                for table in (ROOT / 'data').iterdir():
                    if table.suffix in ('.csv', '.dat'):
                        self.assertEqual(table.read_bytes(), (out / table.name).read_bytes())
                for name in ('Program.cs', 'Gpu.cs', 'kernels.cu', 'CifOutput.cs'):
                    self.assertTrue((out / 'src' / name).is_file(), name)
                if entry.startswith('scripts/'):
                    self.assertTrue((out / 'olex2/xtalrefine.py').is_file())
                else:
                    self.assertEqual((out / 'LICENSE.txt').read_bytes(),
                                     (ROOT / 'integrations/olex2/LICENSE.txt').read_bytes())

    def test_links(self):
        files = list(ROOT.glob('*.md'))
        for folder in ('docs', 'src', 'packaging', 'bench'):
            files.extend((ROOT / folder).rglob('*.md'))
        for page in files:
            for md, html in re.findall(r'\]\(([^)]+)\)|src="([^"]+)"', page.read_text('utf8')):
                path = (md or html).split('#')[0]
                if ':' not in path:
                    self.assertTrue((page.parent / path).exists(), f'{page}: {path}')


if __name__ == '__main__':
    unittest.main()
