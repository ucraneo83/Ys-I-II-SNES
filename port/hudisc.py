#!/usr/bin/env python3
"""hudisc.py ANALYSIS.pickle SPACE:ADDR COUNT ...   code from the disc; SPACE = 80, 81, 82 or an area file (A14)"""
import os, pickle, sys
sys.path.insert(0, os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/reference/PCERecomp/tools/recomp'))
from pcerecomp.opcodes import OPCODES
A = pickle.load(open(sys.argv[1], 'rb')); ID = {n: b for b, n in A['names'].items()}
for spec, n in zip(sys.argv[2::2], sys.argv[3::2]):
    sp, a = spec.split(':'); a = int(a, 16); B = A['bytes'][ID[f'area ${sp[1:]} (bank 86)' if sp[0] == 'A' else f'program $08 (bank {sp})']]; print('---', spec)
    for _ in range(int(n)):
        d = B[a & 0x1FFF:(a & 0x1FFF) + 7].ljust(7, b'\0'); o = OPCODES[d[0]]; print(f"{a:04X} {d[:o.size].hex(' '):14} {o.mnemonic}.{o.mode}", end='   ' if _ % 3 < 2 else '\n'); a += o.size
    print()
