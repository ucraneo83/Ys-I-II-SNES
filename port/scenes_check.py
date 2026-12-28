#!/usr/bin/env python3
"""scenes_check.py DISC DIR...   the map of every scene (pictures of run_all_scenes.sh) against the disc: tiles and colours.
Characters cover a part of it, so a few per cent may differ; a wrong tile or colour set would show as much more."""
import glob, os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../tools')
from ysscenes import *
from PIL import Image
disc = open(sys.argv[1], 'rb').read(); T = scene_table(disc); A, M, S = {}, {}, {}; r = []
def tiles(a, p):
    t = TileSet(a, p); n = len(t.gfx) // 32; g = np.frombuffer(bytes(t.gfx[:n * 32]), np.uint8).reshape(n, 32); px = np.zeros((256, 8, 8), int)
    for pl, o in ((0, 0), (1, 1), (2, 16), (3, 17)): px[:n] |= (np.unpackbits(g[:, o:o + 16:2][:, :8, None], axis=2).astype(int)) << pl
    pal = np.array([(list(q) + [0] * 16)[:16] for q in t.pals] + [[0] * 16] * (16 - len(t.pals))); hi = np.array([(t.high[c] >> 4 if c < len(t.high) else 0) & 7 for c in range(256)])
    v = np.where(px > 0, pal[hi][np.arange(256)[:, None, None], px], pal[0][0]); return np.stack([v >> 3 & 7, v >> 6 & 7, v & 7], -1)
for d in sys.argv[2:]:
    for l in open(d + '/cams.txt'):
        s, cx, cy = map(int, l.split()); f, k = T[s]; a = A.setdefault(f, Area(disc, f)); sc = Scene(a, k); t = S.setdefault((f, sc.tiles), None)
        if t is None: t = S[f, sc.tiles] = tiles(a, sc.tiles)
        m = M.setdefault((f, sc.map), None) or M.__setitem__((f, sc.map), Map(a, sc.map)) or M[f, sc.map]; back = t[0] * 0
        im = np.array(Image.open(f'{d}/m{s:02d}.png').convert('RGB'))[23:151] >> 5
        X = np.arange(cx, cx + 256); Y = np.arange(cy, cy + 128); W, H = m.w * 16, m.h * 16; xs = (X >> 3) & 255 if m.mode & 8 else X >> 3; rows = np.array([list(m.rows[y]) if y < H else [0] * W for y in Y >> 3]); c = rows[:, np.minimum(xs, W - 1)]
        e = t[c, (Y & 7)[:, None], (X & 7)[None, :]]; r.append(((e != im).any(-1).mean() * 100, s))
r.sort(reverse=True); print(f'maps of {len(r)} scenes against the disc: {sum(p < 6 for p, _ in r)} right (characters cover up to 6 %); most different:', ', '.join(f'scene {s} {p:.1f}%' for p, s in r[:9]))
