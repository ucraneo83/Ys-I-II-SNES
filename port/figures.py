#!/usr/bin/env python3
"""figures.py SCENE   the figures of a scene as its list gives them: kind, cell, everything else"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../tools')
from ysscenes import *
i = int(sys.argv[1]); disc = open(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/reference/ys_pce_data.bin'), 'rb').read(); code(Area(disc, 14), 0x6000, 1); T = scene_table(disc); a = Area(disc, T[i][0]); s = Scene(a, T[i][1]); e = a.ev; q = s.actors
others = sorted({x for j in range(57) if T[j][0] == T[i][0] for z in [Scene(a, T[j][1])] for x in (z.actors, z.map, z.sprites) if q < x < 0x8000} | {q + 700}); end = others[0]
at = [p for p in range(q, end) if e[p] == 0x01 and e[p + 1] in range(1, 0x20) and e[p + 4] == 0 and e[p + 5] == 0xFF]
for p, n in zip(at, at[1:] + [end]): print(f'{p:04X} kind {e[p + 1]:02X} at {e[p + 2]},{e[p + 3]}: {e[p + 6:n].hex(" ")}')
