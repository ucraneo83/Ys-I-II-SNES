#!/usr/bin/env python3
"""texts.py DISC ANALYSIS.pickle [-v]   all texts of Ys I's areas, unpacked: which control codes, windows and line lengths occur?
Lists in an area (word 1 of its header): [length][bytes]; $7F n = word n - $40 of the program's dictionary ($83:A3D8)."""
import os, pickle, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../tools')
from ysscenes import *
from collections import Counter
disc = open(sys.argv[1], 'rb').read(); P = pickle.load(open(sys.argv[2], 'rb')); B = P['bytes'][next(b for b, n in P['names'].items() if n == f'program ${ {1: "08", 2: "30"}[BOOK] } (bank 83)')]
DICT = {1: 0x3D8, 2: 0x422}[BOOK]; D, q = [], DICT          # each entry: its length (with the length itself), then the letters
while q < DICT + 0x96 and B[q] < 16: n = B[q]; D.append(B[q + 1:q + n]); q += n
def unpack(raw):
    o, i = bytearray(), 0
    while i < len(raw):
        if raw[i] == 0x7F and i + 1 < len(raw): k = raw[i + 1] - 0x40; o += D[k] if 0 <= k < len(D) else b'<%d>' % k; i += 2
        else: o.append(raw[i]); i += 1
    return bytes(o)
def strings(a):
    q = a.u(2); out = []
    while q < min(0x7FFF, len(a.ev)) and a.ev[q] and len(out) < 256: n = a.ev[q]; out.append(unpack(a.ev[q + 1:q + n])); q += n
    return out
def show(s):
    r, i = '', 0
    while i < len(s):
        c = s[i]
        if c == 0x16 and i + 4 < len(s): r += f'[box {s[i + 1]},{s[i + 2]} {s[i + 3]}x{s[i + 4]}]'; i += 5; continue
        if c < 0x20: r += f'[{c:02X}]'
        elif c == 0x24: r += '/'
        elif c < 0x60: r += chr(c) if c == 0x20 else f'\'{chr(c)}'
        elif c < 0x80: r += chr(c)
        elif 0xA0 <= c < 0xE0: r += chr(c - 0x80)
        else: r += f'<{c:02X}>'
        i += 1
    return r
if __name__ == '__main__':
    print('dictionary', [show(d) for d in D]); T = scene_table(disc); ctl = Counter()
    for f in sorted({f for i, (f, k) in enumerate(T)}):
        s = strings(Area(disc, f)); print(f'file {f:02X}: {len(s)} texts')
        for k, x in enumerate(s):
            ctl.update(c for c in x if c < 0x20 or 0x80 <= c < 0xA0 or c >= 0xE0)
            if '-v' in sys.argv: print(f'  {k:3}: {show(x)}')
    print('codes', {f'{c:02X}': n for c, n in sorted(ctl.items())})
