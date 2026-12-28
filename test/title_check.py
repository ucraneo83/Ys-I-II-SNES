#!/usr/bin/env python3
"""title_check.py DIR [SHEET.png]   pictures of title.lua (t00040.png ...) against the console's title, narrowed as well as it can be done (four dots into three, no limit of colours): how many of 31 steps is a dot off on the average, how many in the worst tile?
A picture may be a few pictures earlier or later than on the console (what does not fit into one vertical blank takes two)"""
import glob, os, sys, numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../port'); from film_look import Film
F = os.path.expanduser(os.environ.get('YS_FILM', os.environ.get('YS_HOME', '~/ys') + '/film') + '/name'); pause, menu, _ = (int(x) for x in open(F + '.txt').read().split()); S = {int(os.path.basename(f)[1:6]): f for f in sorted(glob.glob(sys.argv[1] + '/t*.png'))}; wait = int(open(sys.argv[1] + '/waited.txt').read()) if os.path.exists(sys.argv[1] + '/waited.txt') else 0
MIX = np.array([[0, 1, 3], [1, 2, 2], [2, 3, 1]]); p = np.arange(240) // 3 * 4; m = MIX[np.arange(240) % 3]; I = {}
for t, f in S.items(): im = np.array(Image.open(f).convert('RGB')).astype(float); im = im[::2, ::2] if im.shape[1] == 512 else im; h = im.shape[0]; im = im[(h - 224) // 2:][:224] if h > 224 else im; I[t] = np.round(im / 255 * 31)[:, 8:248]
best = {t: (99, 0, 0) for t in I}; last = None
for s in Film(F + '.bin'):
    near = [t for t in I if -4 <= (t if t <= pause else max(pause, t - wait)) - s.frame <= 24]
    if s.frame >= menu or not near: continue
    k = s.draw()[9:233, s.window()[0]:][:, :320]; c = s.colours(np.where((k & 15 == 0) | (k == 512), 0, k)); im = np.stack([c >> 3 & 7, c >> 6 & 7, c & 7], 2) * 31 / 7; ideal = (im[:, p + m[:, 0]] * m[:, 2][None, :, None] + im[:, p + m[:, 1]] * (4 - m[:, 2])[None, :, None]) / 4
    for t in near:
        d = (I[t][:208] - ideal[:208]) ** 2; tx = ((k >= 272) & (k < 512))[:208].any(1); d[tx] = 0; e = float(np.sqrt(d.mean()))
        if e < best[t][0]: best[t] = (e, float(np.sqrt(d.reshape(26, 8, 30, 8, 3).mean((1, 3, 4))).max()), s.frame)
q = {t: v for t, v in best.items() if v[0] < 99}; bad = [(t, v) for t, v in q.items() if v[0] > 2 or v[1] > 16]          # (without the lines with letters: those are not narrowed, they are looked at below)
def letters(frame, shot, sets):       # the words stand as they do on the console, dot for dot, only moved: every column of every word at the same distance, in its colours -> columns that are wrong, columns
    for s in Film(F + '.bin'):
        if s.frame == frame: break
    k = s.draw()[9:233, s.window()[0]:][:, :320]; g = np.array(Image.open(sys.argv[1] + f'/{shot}.png').convert('RGB')).astype(float); g = g[::2, ::2] if g.shape[1] == 512 else g; h = g.shape[0]; g = np.round((g[(h - 224) // 2:][:224] if h > 224 else g) / 255 * 31); wrong = n = 0
    for pal in sets:
        m = (k >= 256 + pal * 16) & (k < 272 + pal * 16); c = s.colours(np.where(m, k, 0)); con = np.stack([c >> 3 & 7, c >> 6 & 7, c & 7], 2) * 31 / 7; rows = np.flatnonzero(m.any(1)); parts = np.split(rows, np.flatnonzero(np.diff(rows) > 4) + 1)
        for r in parts:
            y = slice(r[0], r[-1] + 1); xs = np.flatnonzero(m[y].any(0)); best = None
            for d in range(-80, 40):          # how far it is moved
                if xs[0] + d < 0 or xs[-1] + d > 255: continue
                w = sum(bool((np.abs(con[y, i] - g[y, i + d])[m[y, i]] > 1.5).any()) for i in xs); best = min(best or (999, 0), (w, d))
            wrong += best[0]; n += len(xs); print(f'   {shot}, set {pal}, lines {r[0]}-{r[-1]}: {len(xs)} columns, moved by {best[1]}, {best[0]} wrong')
    return wrong, n
L = [letters(pause - 1, 'goddess', [1]), letters(menu + 2, 'menu', [1, 10, 11])] if os.path.exists(sys.argv[1] + '/goddess.png') else []; bad += [('letters', l) for l in L if l[0]]; print('letters, columns that are not the console\'s: ' + ', '.join(f'{a} of {b}' for a, b in L))
print(f'title: {len(q)} pictures, off by {np.mean([v[0] for v in q.values()]):.2f} of 31 steps on the average, at most {max(v[0] for v in q.values()):.2f}; worst tile {max(v[1] for v in q.values()):.1f}; ' + ('right' if not bad else f'WRONG: {bad[:6]}')); sys.exit(bool(bad))
