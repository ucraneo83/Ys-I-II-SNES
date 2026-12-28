#!/usr/bin/env python3
"""wide_check.py DIR FILM.bin FIRST [SHEET.png]   the screen of the copyrights (341 dots on the console) as the SNES shows it: every dot of its letters there, each in the original's colour (one step of 31 apart is rounding). DIR: pictures of film.lua, FIRST: the picture of the recording with which the film begins"""
import glob, os, sys, numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../port'); from film_look import Film
D, first = sys.argv[1], int(sys.argv[3]); S = {int(os.path.basename(f)[1:6]): f for f in sorted(glob.glob(D + '/f*.png'))}; want = {first + t + d for t in S for d in range(-3, 4)}; R = {}; good = bad = 0; show = None
for s in Film(sys.argv[2]):
    if s.frame > max(want): break
    if s.frame in want and s.width > 300: c = s.colours(s.draw())[9:233, s.window()[0]:][:, 40:280]; R[s.frame] = np.stack([c >> 3 & 7, c >> 6 & 7, c & 7], 2) * 31 / 7
for t, f in S.items():
    im = np.array(Image.open(f).convert('RGB')).astype(int) >> 3; im = im[::2, ::2] if im.shape[1] == 512 else im; h = im.shape[0]; im = im[(h - 224) // 2:][:224] if h > 224 else im; q = [(int((np.abs(R[first + t + d] - im[:, 8:248]) > 1).any(-1).sum()) + int(im[:, :8].any() or im[:, 248:].any()), d) for d in range(-3, 4) if first + t + d in R]
    if not q: continue
    n, d = min(q, key=lambda v: (v[0], abs(v[1]))); lit = int(R[first + t + d].any(-1).sum()); good += n == 0; bad += n > 0
    if n: print(f'picture {t}: {n} dots differ, the original has {lit} lit')
    if lit > 1000: show = np.hstack([np.round(R[first + t + d] * 255 / 31), im[:, 8:248] * 255 // 31, np.zeros((224, 1, 3))]).astype(np.uint8)
    if lit > 1000 and not n: print(f'picture {t}: all {lit} lit dots right; colours', sorted({tuple(v) for v in im.reshape(-1, 3).tolist()}))
if show is not None and len(sys.argv) > 4: Image.fromarray(show).resize((show.shape[1] * 2, 448), 0).save(sys.argv[4])
print(f'wide screen: {good} of {good + bad} pictures right'); sys.exit(bad > 0 or not good)
