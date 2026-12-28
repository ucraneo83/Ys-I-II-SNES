#!/usr/bin/env python3
"""pair.py ANALYSIS.pickle N PLACE=PLACE ...   Ys I's program ($08) and Ys II's ($30) side by side from two places on, N instructions; bank:address"""
import os, pickle, sys
sys.path.insert(0, os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/reference/PCERecomp/tools/recomp'))
from pcerecomp.opcodes import OPCODES
A = pickle.load(open(sys.argv[1], 'rb')); ID = {n: b for b, n in A['names'].items()}; N = int(sys.argv[2])
def dis(prog, s, a):
    d = A['bytes'][ID[f'program ${prog} (bank {s})']]; r = []; o = a & 0x1FFF
    for _ in range(N):
        op = OPCODES[d[o]]; q = d[o + 1:o + op.size]; r.append(f'{(a & 0xE000) + o:04X} {op.mnemonic.lower():4}{"#" if op.mode == "imm" else ""}{bytes(q[::-1]).hex()}{"" if op.mode in ("imm", "zp", "abs", "impl", "rel") else " " + op.mode}'); o += op.size
        if o > 0x1FF8: break
    return r
for p in sys.argv[3:]:
    x, y = p.split('='); s, a = x.split(':'); t = int(y, 16); print(f'--- {x}  |  {t:04X}'); [print(f'  {u:34}| {v}') for u, v in zip(dis('08', s, int(a, 16)), dis('30', s, t))]
