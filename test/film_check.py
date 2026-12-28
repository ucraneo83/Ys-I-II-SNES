#!/usr/bin/env python3
"""film_check.py DIR FILM.bin FIRST   pictures of film.lua against the recording of the original (FIRST = its picture with which the film begins): every dot, one picture earlier or later is right too"""
import glob, os, sys, numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../port'); from film_look import Film
D, F, first = sys.argv[1], Film(sys.argv[2]), int(sys.argv[3]); S = {int(os.path.basename(f)[1:6]): f for f in glob.glob(D + '/f*.png')}; want = {first + t + d: 0 for t in S for d in range(-3, 4)}; e = np.array([v * 31 // 7 for v in range(8)]); R = {}; broad = set()
for s in F:
    if s.frame > max(want): break
    if s.frame in want and s.width > 300: broad.add(s.frame)
    if s.frame in want and s.width <= 300: q = s.draw()[9:233, :256]; c = s.colours(q); R[s.frame] = np.stack([e[c >> 3 & 7], e[c >> 6 & 7], e[c & 7]], 2).astype(np.uint8)
good = bad = beside = 0; off = {}
for t, f in sorted(S.items()):
    im = np.array(Image.open(f).convert('RGB')).astype(int) >> 3; im = im[::2, ::2] if im.shape[1] == 512 else im; h = im.shape[0]; im = im[(h - 224) // 2:][:224] if h > 224 else im; c = [(int((R[first + t + d] != im).any(-1).sum()), abs(d), d) for d in range(-3, 4) if first + t + d in R]
    if not c: continue
    if min(c)[0] and any(first + t + d in broad for d in range(-3, 4)): beside += 1; continue          # one of the wide pictures: every_picture.py is for those
    n, _, d = min(c); off[d] = off.get(d, 0) + 1
    if n: bad += 1; (print(f'picture {first + t}: {n} dots differ') if bad < 12 else None)
    else: good += 1
print(f'film: {good + bad} pictures compared, {good} equal in every dot, {beside} beside wide ones left out; shifted by {off}'); print(open(D + '/film.txt').read().split('\n')[-2]); sys.exit(bad > 0)
