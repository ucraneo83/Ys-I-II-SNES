#!/usr/bin/env python3
"""bytes.py ANALYSIS.pickle SPACE:ADDR COUNT ...   raw bytes of the program from the disc"""
import pickle, sys
A = pickle.load(open(sys.argv[1], 'rb')); ID = {n: b for b, n in A['names'].items()}
for spec, n in zip(sys.argv[2::2], sys.argv[3::2]):
    sp, a = spec.split(':'); a = int(a, 16); B = A['bytes'][ID[f'area ${sp[1:]} (bank 86)' if sp[0] == 'A' else f'program $08 (bank {sp})']]
    for k in range(0, int(n), 16): print(f'{a + k:04X}', B[a + k & 0x1FFF:(a + k & 0x1FFF) + min(16, int(n) - k)].hex(' '))
