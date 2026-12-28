#!/usr/bin/env python3
"""Compare the walking rule with a recorded playthrough: walk_check.py DISC STATELOG FRAMES"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../tools')
from ysarea import *
from collections import Counter
A = Area(open(sys.argv[1], 'rb').read(), 14); m = Map(A, 0x2D); t = TileSet(A, 0xC5)
n = int(sys.argv[3]); rec = os.path.getsize(sys.argv[2]) // n; f = open(sys.argv[2], 'rb'); c = Counter(); bad = []; prev = None; seen = set()
for i in range(n):
    r = f.read(rec); w = lambda a: r[a - 0x2000] | r[a - 0x1FFF] << 8
    x = r[0x75]
    if r[0xC59:0xC61] != bytes([8, 8, 0, 3, 0x45, 0, 0, 0]) and r[0xC59:0xC5F] != bytes([8, 8, 3, r[0xC5C], 0x45, 0]) and (r[0xC59], r[0xC5A], r[0xC5D], r[0xC5E]) != (8, 8, 0x45, 0) or r[0x6D] != 1 or x >= 0x30: prev = None; continue
    a = r[0x76]; X = w(0x2063) * 8 + r[0xC3B] + (r[0xF78 + a] | r[0xFB8 + a] << 8); Y = w(0x2065) * 8 + r[0xC3C] + (r[0xFF8 + a] | r[0x1038 + a] << 8)
    X &= 0xFFFF; Y &= 0xFFFF; left, req, lay = r[0xB3F + x], r[0x1080], r[0x856 + x] & 0xC0
    if prev:
        pl, pX, pY, preq, play, pface = prev
        new = left == 8 and pl != 8 and (X, Y) == (pX, pY)
        stuck = req == 0xFE and preq != 0xFE and left == 0
        if new and r[0xA66 + x] != 32: c["knocked back, skipped"] += 1        # not a walking step
        elif (new or stuck) and X % 8 == 0 and Y % 8 == 0:
            d = req if new else r[0x886 + x] >> 2 & 3
            if d < 4:
                got = r[0xB0F + x] if new else None
                p, nl = step(m, t, X // 8, Y // 8, d, play)
                k = 'blocked' if got is None else 'slide' if got != d else 'step'; c[k, 'right' if p == got else 'WRONG'] += 1; seen.add((X, Y))
                if p == got and new and nl != lay: c['layer', 'WRONG'] += 1
                if p != got: bad.append((i, X // 8, Y // 8, d, 'game', got, 'rule', p, hex(play)))
    prev = (left, X, Y, req, lay, 0)
print(os.path.basename(sys.argv[2]), dict(c), 'places', len(seen)); print(bad[:12])
