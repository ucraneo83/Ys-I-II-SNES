#!/usr/bin/env python3
"""exits_list.py > exits.txt   every exit of Ys I's scenes for play.lua: scene trigger x y w h direction(DURL) target entry; staircases inside a scene: and the cell where he arrives"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../tools')
from ysscenes import *
disc = open(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/reference/ys_pce_data.bin'), 'rb').read(); code(Area(disc, REF), 0x6000, 1); T = scene_table(disc); A = {}
for i, (f, k) in enumerate(T):
    if not playable(T, i): continue
    a = A.setdefault(f, Area(disc, f)); s = Scene(a, k)
    for j, t in enumerate(s.trig):
        x = exits(a, t)
        for d, z, en, q in x: print(i, j, t[0], t[1], t[2], t[3], 'DURL'[d], i if z is None else z, en)
        for d in range(4 if not x else 0):
            for fill in (0, 255):
                r = run(a, t[4], d, fill)
                if 0x48CC in r[2] and r[1] is not None and r[1] < len(s.trig): u = s.trig[r[1]]; print(i, j, t[0], t[1], t[2], t[3], 'DURL'[d], i, r[1], u[0] + (u[2] >> 1), u[1] + (u[3] >> 1)); break
