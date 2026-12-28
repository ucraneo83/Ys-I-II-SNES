#!/usr/bin/env python3
"""panels.py OUT.png NAME [COUNT]   ours (left) and the original (right) for passes with an open panel, of a run_compare stretch"""
import glob, os, sys, numpy as np; from PIL import Image
T = os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/test/dots_') + sys.argv[2]; L = os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/loop/') + sys.argv[2] + '.pics'; frames = [int(x) for x in open(T + '/frames.txt')]
h = [int(l.split()[0]) for l in open(T + '/cams.txt') if l.split()[3] == '1' and os.path.exists(f'{L}/q{frames[int(l.split()[0])] + 1:06d}.ppm')]
n = int(sys.argv[3]) if len(sys.argv) > 3 else 10; keep, last = [], None
for p in h:                                     # only passes whose panel looks different from the one before
    a = np.array(Image.open(f'{T}/p{p:05d}.png').convert('RGB'))[20:155]; k = (a[:, 124:] > 60).tobytes()
    if k != last and a[:, 124:].max() > 200: keep.append(p)
    last = k
rows = []
for p in keep[:n]:
    a = np.array(Image.open(f'{T}/p{p:05d}.png').convert('RGB'))[20:155]; b = np.array(Image.open(f'{L}/q{frames[p] + 1:06d}.ppm').convert('RGB'))[24:159, 8:328]; rows.append(np.hstack([a, np.full((135, 6, 3), 90, np.uint8), b]))
if not rows: sys.exit("no pictures with a panel")
m = (len(rows) + 1) // 2; rows += [np.zeros_like(rows[0])] * (2 * m - len(rows)); Image.fromarray(np.vstack([np.hstack(rows[i * 2:i * 2 + 2]) for i in range(m)])).save(sys.argv[1]); print(len(keep), 'different panels, passes', keep)
