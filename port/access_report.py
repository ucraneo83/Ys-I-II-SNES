#!/usr/bin/env python3
"""access_report.py ANALYSIS.pickle FILE.acc...   which banks and pages do the instructions of Ys I's program touch?"""
import os, pickle, struct, sys
from collections import Counter, defaultdict
sys.path.insert(0, os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/reference/PCERecomp/tools/recomp'))
from pcerecomp.opcodes import OPCODES
A = pickle.load(open(sys.argv[1], 'rb'))
IDS = {n: b for b, n in A['names'].items()}; PRG = {0: IDS['program $08 (bank 80)'], 1: IDS['program $08 (bank 81)'], 2: IDS['program $08 (bank 82)'], 3: IDS['program $08 (bank 83)']}; RES = IDS['resident $00 (bank 80)']
def load(fn):
    d = open(fn, 'rb').read(); n = struct.unpack_from('<I', d, 4)[0]; p = 8; out = {}
    for i in range(n):
        sig, fr = struct.unpack_from('<II', d, p); p += 8; out[sig] = (fr, struct.unpack_from('<131072I', d, p)); p += 0x80000
    return out
cnt = [0] * 65536; mask = [0] * 65536; frames = 0; allp = defaultdict(int)
# Ys I's program: its bank $81 code at $7167 is what the analysis holds
B1 = A['bytes'][PRG[1]]; TOTAL = {}
for fn in sys.argv[2:]:
    for sig, (fr, v) in load(fn).items():
        allp[sig] += fr; TOTAL.setdefault(sig, ([0] * 65536, [0] * 65536)); c, m = TOTAL[sig]
        for i in range(65536):
            if v[2 * i]: c[i] += v[2 * i]; m[i] |= v[2 * i + 1]
print('programs (signature: frames)', {f'{k:08X}': v for k, v in allp.items()})
ok = {(b, o) for _, b, o in A['code']}
def fit(c):   # share of executed addresses of bank $81 that are instructions of program $08
    ex = [i for i in range(0x2000, 0x4000) if c[i]]; return sum((PRG[1], i - 0x2000) in ok for i in ex) / max(1, len(ex)), len(ex)
for s, (c, m) in TOTAL.items(): print(f'{s:08X}', 'fit to program $08: %.3f of %d' % fit(c))
best = max(TOTAL, key=lambda s: (fit(TOTAL[s][0])[0] > .98, fit(TOTAL[s][0])[1])); c, m = TOTAL[best]; frames = allp[best]
print('Ys I =', f'{best:08X}', frames, 'frames'); pickle.dump((c, m, frames), open(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/access/ys1.pickle'), 'wb'))
BIT = ['zp', 'stack', 'ram', 'io', '80', '81', '82', '83', '84', '85', '86', '87', 'other']
sets = Counter(); ex = defaultdict(list); tot = 0; per = Counter()
for i in range(65536):
    if not c[i]: continue
    bk = i >> 13; o = i & 0x1FFF; tot += c[i]; per[bk] += 1
    if bk == 6: continue
    b = RES if bk == 0 and (RES, o) in ok else PRG.get(bk)
    d = A['bytes'][b][o:o + 7].ljust(7, b'\0'); op = OPCODES[d[0]]; mk = m[i]
    if not mk & 0x1FFF: continue
    who = tuple(BIT[k] for k in range(13) if mk >> k & 1); ind = op.mode.startswith('ind') or op.mode.startswith('zpind') or 'ind' in op.mode
    if (ind or set(who) - {'zp', 'stack', 'ram'}):
        pg = ''.join(str(k) for k in range(8) if mk >> 16 & 1 << k); key = (f'{0x80 + bk:02X}', op.mnemonic if not ind else 'ptr ' + op.mnemonic, who, pg); sets[key] += 1
        at = (0x4000 if bk == 0 else 0x6000 if bk < 3 else 0xA000) + o; ex[key].append(f'{at:04X}({c[i] / frames:.1f})')
print('instructions run:', {f'{0x80 + k:02X}': v for k, v in sorted(per.items())}, 'per frame %.0f' % (tot / frames))
for k, n in sorted(sets.items()): print(k[0], f'{k[1]:8}', '+'.join(k[2]), 'page', k[3], n, ' '.join(ex[k][:10]), '...' if n > 10 else '')
