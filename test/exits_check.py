#!/usr/bin/env python3
"""The decoded exits against a recorded playthrough (state log on standard input): exits_check.py DISC NAME"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../tools')
from ysscenes import *
from collections import Counter
disc = open(sys.argv[1], 'rb').read(); T = scene_table(disc); A = {}; code(Area(disc, 14), 0x6000, 1)
S = lambda i: (A.setdefault(T[i][0], Area(disc, T[i][0])), Scene(A[T[i][0]], T[i][1]))
f = sys.stdin.buffer; REC = 0x2000 + 512 + 242 * 4; prev = None; c = Counter(); bad = []; pend = None; n = 0; kinds = set(); hist = []
while True:
    r = f.read(REC)
    if len(r) < REC: break
    n += 1; w = lambda a: r[a - 0x2000] | r[a - 0x1FFF] << 8
    x, a, sc, en = r[0x75], r[0x76], r[0x6D], r[0x6E]
    if x >= 0x30 or a >= 64 or not (r[0xEB6 + a] & 0x80) or sc >= SCENES: prev = None; continue
    P = (w(0x71) if False else w(0x2071), w(0x2073)); left = r[0xB3F + x]; face = r[0x886 + x] >> 2 & 3
    cur = (sc, en, P, face)
    if prev and sc != prev[0] and r[0x3E]: c['menu, skipped'] += 1
    elif prev and sc != prev[0] and playable(T, sc) and playable(T, prev[0]):
        ar, s = S(prev[0]); X, Y = P; hit = [t for t in s.trig if 0 <= X - t[0] < t[2] and 0 <= Y - t[1] < t[3]]
        ex = [q for t in hit[:1] for q in exits(ar, t) if q[1] == sc and q[2] == en]
        c['exits right' if any(q[0] == prev[3] for q in ex) else 'exits OTHER'] += 1; kinds.add((prev[0], sc, en))
        if not any(q[0] == prev[3] for q in ex): bad.append((n, 'from', prev, 'to', (sc, en), 'decoded', [exits(ar, t) for t in hit[:1]]))
        elif en < len(S(sc)[1].trig): pend = (sc, arrival(S(sc)[0], S(sc)[1].trig[en]), n)
    if pend:
        if n - pend[2] > 400 or sc != pend[0]: c['arrival not seen'] += 1; pend = None
        elif P == pend[1][:2]: c['arrival right'] += 1; pend = pend[0], pend[1], 0; pend = None
    prev = cur
print(sys.argv[2], n, 'frames', dict(c), len(kinds), 'different exits'); print('  ', bad[:6])
