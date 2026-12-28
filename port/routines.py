#!/usr/bin/env python3
"""routines.py ANALYSIS.pickle [N]   instructions per frame by routine, from ~/ys/access/ys1.pickle (see access_report.py)"""
import os, pickle, sys
from bisect import bisect_right
sys.path.insert(0, os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/reference/PCERecomp/tools/recomp'))
from pcerecomp.opcodes import OPCODES
A = pickle.load(open(sys.argv[1], 'rb')); N = int(sys.argv[2]) if len(sys.argv) > 2 else 60
c, m, frames = pickle.load(open(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/access/ys1.pickle'), 'rb'))
IDS = {n: b for b, n in A['names'].items()}; RES = IDS['resident $00 (bank 80)']; PRG = [IDS[f'program $08 (bank {k})'] for k in (80, 81, 82, 83)]
B = [bytearray(A['bytes'][p]) for p in PRG]; ok = {(b, o) for _, b, o in A['code']}
for o in range(0x2000):
    if (RES, o) in ok:
        for k in range(OPCODES[A['bytes'][RES][o]].size): B[0][min(o + k, 0x1FFF)] = A['bytes'][RES][min(o + k, 0x1FFF)]
BASE = [0x4000, 0x6000, 0x6000, 0xA000]
starts = [set(), set(), set(), set()]
for bk in range(4):
    for o in range(0x2000):
        i = bk << 13 | o
        if not c[i]: continue
        op = OPCODES[B[bk][o]]
        if op.mnemonic == 'JSR' and op.mode == 'abs':
            t = B[bk][(o + 1) & 0x1FFF] | B[bk][(o + 2) & 0x1FFF] << 8
            if 0x4000 <= t < 0x6000: starts[0].add(t - 0x4000)
            elif 0x6000 <= t < 0x8000 and bk in (1, 2): starts[bk].add(t - 0x6000)
            elif 0xA000 <= t < 0xC000: starts[3].add(t - 0xA000)
            if t in (0x4B63, 0x4B69, 0x4B6F):
                w = B[bk][o + 5] | B[bk][o + 6] << 8; k = {0x4B63: 2, 0x4B69: 1, 0x4B6F: 2}[t]   # corrected below by what ran
                for k in (1, 2):
                    if c[k << 13 | w & 0x1FFF]: starts[k].add(w & 0x1FFF)
        if op.mnemonic == 'BSR': d = B[bk][o + 1]; starts[bk].add((o + 2 + d - (256 if d > 127 else 0)) & 0x1FFF)
rows = []
for bk in range(4):
    s = sorted(starts[bk]); tot = {}
    for o in range(0x2000):
        n = c[bk << 13 | o]
        if n: j = bisect_right(s, o) - 1; k = s[j] if j >= 0 else 0; e = tot.setdefault(k, [0, 0, 0]); e[0] += n; e[1] += 1; e[2] = max(e[2], c[bk << 13 | k])
    rows += [(v[0] / frames, f'{0x80 + bk:02X}:{BASE[bk] + k:04X}', v[2] / frames, v[1]) for k, v in tot.items()]
rows.sort(reverse=True); print(frames, 'frames;', 'all %.0f' % sum(r[0] for r in rows))
for i in range(0, min(N, len(rows)), 3): print('   '.join(f'{r[1]} {r[0]:8.1f}/f calls {r[2]:6.2f} size {r[3]:4}' for r in rows[i:i + 3]))
