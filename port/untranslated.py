#!/usr/bin/env python3
"""untranslated.py ANALYSIS.pickle LOGIC.json HOOKS.txt RAN ...   instructions of Ys I that really ran in the recordings (scan_code.sh)
but that the translation does not contain. Pieces that hooks.txt replaces or skips are marked; the others would stop the game."""
import json, os, pickle, re, sys
sys.path.insert(0, os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/reference/PCERecomp/tools/recomp'))
from pcerecomp.opcodes import OPCODES
A = pickle.load(open(sys.argv[1], 'rb')); have = set(json.load(open(sys.argv[2]))['labels']); hooks = {}
for l in open(sys.argv[3]):
    if m := re.match(r'(\w+):(\w{4}) (.*?)(\s+#|$)', l): hooks[m[1], int(m[2], 16)] = m[3]
ran = bytearray(259 * 1024); YS1 = {int(x[1:3], 16) for x in have if x[0] == 'A'}; pure = 0      # Ys II has the same engine: its areas are other files
for f in sys.argv[4:]:
    d = open(f, 'rb').read(); files = {k for k in range(256) if any(d[(3 + k) * 1024:(4 + k) * 1024])}
    one = bool(files) and files <= YS1 | {0, 0xFF}; pure += one                                            # the program itself: only from recordings of Ys I alone
    for i in range(0 if one else 3 * 1024, len(d)):
        if d[i]: ran[i] |= d[i]
print(pure, 'recordings of Ys I alone')
ID = {n: b for b, n in A['names'].items()}; tot = seen = 0; bad = []
for s in range(259):
    sp, base = (('80', 0x4000), ('81', 0x6000), ('82', 0x6000))[s] if s < 3 else (f'A{s - 3:02X}', 0x6000)
    b = ID.get(f'area ${sp[1:]} (bank 86)' if sp[0] == 'A' else f'program $08 (bank {sp})')
    if b is None or s >= 3 and s - 3 not in YS1: continue
    pcs = [base + i for i in range(8192) if ran[s * 1024 + (i >> 3)] >> (i & 7) & 1]; seen += len(pcs); B = A['bytes'][b]
    jump = lambda a: B[a & 0x1FFF] == 0x80 and B[(a - 3) & 0x1FFF] == 0x20            # BRA behind a call: over its parameters, resolved at build time
    miss = [a for a in pcs if f'{sp}:{a:04X}' not in have and not jump(a)]
    if not miss: continue
    runs = []
    for a in miss:
        n = OPCODES[A['bytes'][b][a & 0x1FFF]].size
        if runs and a <= runs[-1][1] + 6: runs[-1][1] = a + n; runs[-1][2] += 1
        else: runs.append([a, a + n, 1])
    tot += len(miss); print(f'{sp}: {len(miss)} of {len(pcs)} instructions that ran:', ' '.join(f'{r[0]:04X}-{r[1] - 1:04X}' + next((f'({v.split()[0]} at {k[1]:04X})' for k, v in hooks.items() if k[0] == sp and r[0] - 4 <= k[1] <= r[1]), '') for r in runs))
print(f'{tot} of {seen} instructions are not translated')
