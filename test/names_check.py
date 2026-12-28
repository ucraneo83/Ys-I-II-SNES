#!/usr/bin/env python3
"""names_check.py DIR   the makers' names at the end of Ys II, on the SNES (pictures of run_film_test.sh two3) against the console: every line of text dot for dot, letters and the gaps between them; a line may only be moved as a whole
(by 12 dots, centred ones by 30 or 35: the console's picture is 320 dots wide, ours 256)"""
import glob, os, re, sys, numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../port'); from film_look import Film
I = {}; best = {}
for f in glob.glob(sys.argv[1] + '/f*.png'): im = np.array(Image.open(f).convert('RGB')); im = im[::2, ::2] if im.shape[1] == 512 else im; h = im.shape[0]; I[int(re.findall(r'f(\d+)', f)[-1])] = im[(h - 224) // 2:][:224]
want = {k + 201 + d: (k, d) for k in I for d in (0, 1, 2, 3, -1, -2, -3)}
def lines(white):
    rows = np.flatnonzero(white.any(1)); r = []
    for b in np.split(rows, np.flatnonzero(np.diff(rows) > 5) + 1) if len(rows) else []:
        if b[0] > 8 and b[-1] < 215 and 8 <= len(b) <= 20: m = white[b[0]:b[-1] + 1]; x = np.flatnonzero(m.any(0)); r.append((int(b[0]), int(x[0]), m[:, x[0]:x[-1] + 1]))
    return r
def score(a, con):
    w = a.min(2) > 200; key = a.astype(int) @ [65536, 256, 1]; near = (key != np.bincount(key.ravel()).argmax()) & ~w; good = 0; L = lines(con.min(2) > 200); miss = []
    for _ in range(12): near[1:] |= near[:-1].copy(); near[:-1] |= near[1:].copy(); near[:, 1:] |= near[:, :-1].copy(); near[:, :-1] |= near[:, 1:].copy()          # (the walking figures hold white dots too)
    for y, x, m in L:
        h, l = m.shape; e = 9999
        for d in (-12, -35, -30):
            for dy in (-1, 0, 1):
                if x + d < 0 or x + d + l > 256 or y + dy + h > 224 or y + dy < 0: continue
                box = np.zeros((h, 256), bool); box[:, x + d:x + d + l] = m; e = min(e, int(((box != w[y + dy:y + dy + h]) & ~near[y + dy:y + dy + h]).sum()))
        good += e == 0; miss += [(y, x, e)] if e else []
    return good, len(L), miss
for s in Film(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/film/two3.bin')):
    if s.frame > max(want): break
    if s.frame not in want or s.width <= 300: continue
    k, d = want[s.frame]; q = s.draw(False)[9:233, s.window()[0]:][:, :320]; c = s.colours(np.where((q & 15 == 0) | (q == 512), 0, q)); r = score(I[k], np.stack([c >> 3 & 7, c >> 6 & 7, c & 7], 2) * 36)
    if r[1] and (k not in best or r[0] - r[1] > best[k][0] - best[k][1]): best[k] = r
n, good = sum(b[1] for b in best.values()), sum(b[0] for b in best.values()); bad = good < n or n < 20
print(f'names: {len(best)} pictures, {good} of {n} lines the same dot for dot: ' + (f'WRONG {[(k, b[2]) for k, b in sorted(best.items()) if b[2]][:4]}' if bad else 'right')); sys.exit(bad)
