"""Recompute the median timings on the single RTX 3090 system. Python 3."""
import csv
from collections import defaultdict
from pathlib import Path
from statistics import median

base=Path(__file__).resolve().parent
def read(name):
    with (base/name).open(encoding="utf-8",newline="") as f:
        return list(csv.DictReader(f))

groups=defaultdict(list)
gpu={}
for r in read('cpu-pairs.csv'):
    if not (r['xtr_cycles']==r['xl_cycles']=='20' and r['cpus']==r['xl_threads'] and r['xtr_M']==r['xl_M']):
        raise ValueError('Observation count, CPU limit or cycle count mismatch')
    groups[r['case'],int(r['cpus'])].append(r)
for r in read('gpu-replays.csv'):
    case=r['case']
    m=groups[case,14][0]
    if r['cycles']!='20' or (r['m'],r['p'])!=(m['xtr_M'],m['xtr_P']):
        raise ValueError('GPU workload mismatch')
    gpu[case,r['mode']]=float(r['wall_seconds'])
print('| Case | CPU limit | P (XTR / XL) | Pairs | XTR CPU (s) | XL (s) | CPU / XL | GPU FP64 (s) | Ozaki-7 (s) |')
print('|---|---:|---:|---:|---:|---:|---:|---:|---:|')
for (case,n),rows in sorted(groups.items(),key=lambda x:(x[0][0].startswith('M0'),x[0])):
    x,y=[median(float(r[k]) for r in rows) for k in ('xtr_s','xl_s')]
    p=rows[0]['xtr_P']+' / '+rows[0]['xl_P']
    native,oz=[f'{gpu[case,k]:.3f}' if n==14 and (case,k) in gpu else '—' for k in ('fp64','ozaki7')]
    print(f'| {case} | {n} | {p} | {len(rows)} | {x:.3f} | {y:.3f} | {x/y:.2f} | {native} | {oz} |')
