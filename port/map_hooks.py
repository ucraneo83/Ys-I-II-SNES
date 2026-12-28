#!/usr/bin/env python3
"""map_hooks.py ANALYSIS.pickle HOOKS [FROM TO]   where are the places of hooks.txt (program $08, Ys I) in another program of the disc ($30, Ys II)?
Compares the instructions around each place (kind and addressing, without addresses); constants count extra. Prints: place, its counterpart, how alike (0-100), runner-up"""
import os, pickle, re, sys
sys.path.insert(0, os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/reference/PCERecomp/tools/recomp'))
from pcerecomp.opcodes import OPCODES
A = pickle.load(open(sys.argv[1], 'rb')); ID = {n: b for b, n in A['names'].items()}; f, t = (sys.argv[3:5] + ['08', '30'])[:2] if len(sys.argv) > 4 else ('08', '30')
code = {}
for p, b, o in A['code']: code.setdefault(b, set()).add(o)
def listing(b):
    d = A['bytes'][b]; r = []
    for o in sorted(code.get(b, ())):
        op = OPCODES[d[o]]; v = d[o + 1] if op.mode == 'imm' and op.size > 1 else None; r.append((o, (op.mnemonic, op.mode), v))
    return r
L = {}
def lst(b): return L.setdefault(b, listing(b))
def ctx(r, i, n): return [(r[k][1], r[k][2]) if 0 <= k < len(r) else None for k in range(i - n, i + n + 1)]
def score(a, b):
    s = m = 0
    for k, (x, y) in enumerate(zip(a, b)):
        w = 3 if k == len(a) // 2 else 1.5 if abs(k - len(a) // 2) < 4 else 1; m += w
        if x and y and x[0] == y[0]: s += w * (1 if x[1] == y[1] else .6)
        elif not x and not y: s += w
    return 100 * s / m
def find(b0, o, targets, n=10):
    r = lst(b0); i = next((k for k, q in enumerate(r) if q[0] == o), None)
    if i is None: return None
    a = ctx(r, i, n); best = []
    for b1 in targets:
        q = lst(b1)
        for j in range(len(q)):
            if q[j][1] != r[i][1]: continue
            best.append((score(a, ctx(q, j, n)), b1, q[j][0]))
    best.sort(reverse=True); return best[:2]
base = {'80': 0x4000, '81': 0x6000, '82': 0x6000, '83': 0xA000}
if __name__ == '__main__':
    good = weak = 0
    for l in open(sys.argv[2]):
        m = re.match(r'(80|81|82|83):([0-9A-F]{4}) (.*)', l)
        if not m: continue
        s, a = m[1], int(m[2], 16)
        if s == '80' and a < 0x47D7: print(f'{s}:{a:04X} the same (resident part)   {m[3][:60]}'); good += 1; continue
        r = find(ID[f'program ${f} (bank {s})'], a & 0x1FFF, [ID[f'program ${t} (bank {s})']])
        if not r: print(f'{s}:{a:04X} ?   {m[3][:70]}'); weak += 1; continue
        x = r[0]; ok = x[0] > 80 and (len(r) < 2 or x[0] - r[1][0] > 6); good += ok; weak += not ok
        print(f'{s}:{a:04X} -> {base[s] + x[2]:04X} {x[0]:3.0f} (next {r[1][0]:.0f} at {base[s] + r[1][2]:04X}){"" if ok else "  <-- LOOK"}   {m[3][:60]}' if len(r) > 1 else f'{s}:{a:04X} -> {base[s] + x[2]:04X} {x[0]:.0f}   {m[3][:60]}')
    print(good, 'found,', weak, 'to look at')
