#!/usr/bin/env python3
"""check_maps.py DISC data.bin   (YS_BOOK=1|2) are the converted maps the disc's? Every cell of every scene is looked up the way src/ys.asm does it (scene record, map byte, cell word, tile, colour) and its 64 dots are compared
with the picture made from the disc alone"""
import os, struct, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from ysscenes import *
disc, r = open(sys.argv[1], 'rb').read(), bytes(0x8000) + open(sys.argv[2], 'rb').read(); T = scene_table(disc); A = {}; e = lambda v: v << 2 | v >> 1; col = lambda c: e(c & 7) << 10 | e(c >> 6 & 7) << 5 | e(c >> 3 & 7); at = lambda a, b: (b - 0x80) * 0x8000 + (a & 0x7FFF); cells = wrong = 0
def dots(b): b = np.frombuffer(bytes(b), np.uint8).reshape(-1, 32); return sum(np.unpackbits(b[:, [o + y * 2 for y in range(8)]][:, :, None], axis=2).astype(int) << k for k, o in enumerate((0, 1, 16, 17)))
for i in range(PLAY):
    f, k = T[i]; a = A.setdefault(f, Area(disc, f)); s = Scene(a, k); ts = TileSet(a, s.tiles); m = Map(a, s.map); c = np.array([list(q) for q in m.rows]); q = struct.unpack_from('<10H', r, 0x8000 + i * 32); h, w = c.shape; assert (q[2], q[3]) == (w, h), i
    p = at(q[0], q[1]); rows = []
    for y in range(h): z = at(r[p + y * 3] | r[p + y * 3 + 1] << 8, r[p + y * 3 + 2]); assert z >> 15 == z + w - 1 >> 15; rows.append(list(r[z:z + w]))          # the list of its rows; none crosses a bank
    d = np.array(rows); b = at(q[6], q[7]); gx = dots(r[b:b + 8192]); word = np.frombuffer(r, '<u2', 256, b + 8192); pal = np.frombuffer(r, '<u2', 128, b + 8192 + 512 + 256 + 2048)
    g2 = dots(bytes(ts.gfx)[:8192].ljust(8192, b'\0')); pl = np.array([[col(v) for v in (x + [0] * 16)[:16]] for x in ts.pals] + [[0] * 16] * 8)[:8]; use = np.unique(np.stack([c.ravel(), d.ravel()], 1), axis=0); bad = {}
    for u, v in use:
        x = gx[word[v] & 0x3FF]; mine = np.where(x > 0, pal[(word[v] >> 10 & 7) * 16 + x], pal[0]); z = g2[u] if u < len(g2) else np.zeros((8, 8), int); hi = ts.high[u] if u < len(ts.high) else 0; his = np.where(z > 0, pl[hi >> 4 & 7][z], pl[0][0])
        if (mine != his).any(): bad[int(u), int(v)] = int((mine != his).sum())
    n = sum(int(((c == u) & (d == v)).sum()) for u, v in bad); cells += c.size; wrong += n
    if n: print(f'scene {i}: {n} of {c.size} cells differ, e.g. {list(bad.items())[:3]}{" (blocks that change with the story)" if m.mode & 0x10 else ""}')
print(f'book {BOOK}: {PLAY} scenes, {cells} cells compared, {wrong} differ'); sys.exit(0)
