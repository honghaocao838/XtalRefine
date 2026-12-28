"""Regenerate factual symmetry data with Gemmi 0.7.5 (development only)."""
from pathlib import Path
import gemmi

ROOT = Path(__file__).resolve().parents[1]
TABLE_DIR = ROOT / "data" if (ROOT / "data").is_dir() else ROOT


rows=[]
for group in gemmi.spacegroup_table():
    if group.number>74:
        continue
    operations=list(group.operations())
    if any(op.rot[i][j] for op in operations for i in range(3) for j in range(3) if i!=j):
        continue
    if any(abs(op.rot[i][i])!=24 for op in operations for i in range(3)):
        continue
    rows.append('|'.join([str(group.number),group.xhm(),group.hall,group.qualifier,
                          ';'.join(op.triplet() for op in operations)]))
(TABLE_DIR / 'spacegroups.dat').write_text('\n'.join(rows)+'\n',encoding='utf-8')
print('Generated',len(rows),'settings using Gemmi',gemmi.__version__)
