#!/usr/bin/env python3
"""dis_pce.py ANALYSIS.pickle NAME FROM TO   instructions of a part of the original that the analysis knows, NAME like 'area $36 (bank 86)' or 'program $30 (bank 82)'; addresses as the program sees them"""
import os, pickle, sys
sys.path.insert(0, os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/reference/PCERecomp/tools/recomp'))
from pcerecomp.opcodes import OPCODES
A = pickle.load(open(sys.argv[1], 'rb')); ID = {n: b for b, n in A['names'].items()}; b = ID[sys.argv[2]]; d = A['bytes'][b]; a, z = int(sys.argv[3], 16), int(sys.argv[4], 16); C = {o for _, q, o in A['code'] if q == b}; hi = a & 0xE000; o = a & 0x1FFF; line = []
while o <= z & 0x1FFF:
    if o not in C:
        s = o
        while o <= z & 0x1FFF and o not in C: o += 1
        line.append(f'[{hi + s:04X} data {bytes(d[s:min(o, s + 24)]).hex(" ")}{" ..." if o - s > 24 else ""}]'); continue
    op = OPCODES[d[o]]; q = bytes(d[o + 1:o + op.size]); v = f'{hi + ((o + 2 + (q[0] ^ 0x80) - 0x80) & 0x1FFF):04X}' if op.mode == 'rel' else q[::-1].hex().upper()
    line.append(f'{hi + o:04X} {op.mnemonic.lower()}{" #" if op.mode == "imm" else " "}{v}{ {"absx": ",x", "absy": ",y", "zpx": ",x", "zpy": ",y", "izy": " (),y", "izx": " (,x)", "izp": " ()", "ind": " ()", "indx": " (,x)"}.get(op.mode, "")}'); o += op.size
print(' | '.join(line))
