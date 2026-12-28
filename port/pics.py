#!/usr/bin/env python3
"""pics.py DISC [OUT.png]   the portraits of Ys I's houses (scenes 64-72): tiles, colours, and the picture itself"""
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../tools')
from ysscenes import *
disc = open(sys.argv[1], 'rb').read(); T = scene_table(disc); A = {}; out = []
for i in range(64, 73):
    f, k = T[i]; a = A.setdefault(f, Area(disc, f)); r = a.u((8 + k) * 2); pic, ts, spr, rt = (a.u(r + 1 + j * 2) for j in range(4)); song = a.ev[r + 9]
    t = TileSet(a, ts); z = Lz(a.od, pic); w = [z.next() | z.next() << 8 for _ in range(256)]; n = len(t.gfx) // 32; pals = sorted({x >> 12 for x in w})
    print(f'scene {i} file {f:02X} picture {pic:04X} set {ts:04X} tiles {n} colours {len(t.pals)} sets used {pals} highest tile {max(x & 0xFFF for x in w)} sprites {spr:04X} routine {rt:04X} song {song:02X}; same tile, other colours:', len({x & 0xFFF for x in w}), len(set(w)))
    im = np.zeros((128, 128), int); g = bytes(t.gfx)
    for c, x in enumerate(w):
        o = (x & 0xFFF) * 32
        if o + 32 > len(g): continue
        for y in range(8):
            for b in range(8):
                v = sum((g[o + q + y * 2] >> 7 - b & 1) << s for s, q in ((0, 0), (1, 1), (2, 16), (3, 17))); im[c // 16 * 8 + y, c % 16 * 8 + b] = t.pals[x >> 12][v] if x >> 12 < len(t.pals) else 0
    out.append(np.stack([im >> 3 & 7, im >> 6 & 7, im & 7], -1) * 36)
if len(sys.argv) > 2:
    from PIL import Image
    Image.fromarray(np.vstack([np.hstack(out[k:k + 5] + [np.zeros((128, 128, 3), int)] * (5 - len(out[k:k + 5]))) for k in (0, 5)]).astype(np.uint8)).save(sys.argv[2])
