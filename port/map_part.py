#!/usr/bin/env python3
"""map_part.py SCENE X0 Y0 X1 Y1   the flags of the cells as on the disc: # closed, u/o one layer, 8 closed to others than Adol, 2 bit 5, . open; T = trigger"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../tools')
from ysscenes import *
i, x0, y0, x1, y1 = map(int, sys.argv[1:6]); disc = open(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/reference/ys_pce_data.bin'), 'rb').read(); code(Area(disc, 14), 0x6000, 1); T = scene_table(disc)
a = Area(disc, T[i][0]); s = Scene(a, T[i][1]); m = Map(a, s.map); ts = TileSet(a, s.tiles); tr = {(t[0] + x, t[1] + y) for t in s.trig for x in range(t[2]) for y in range(t[3])}
def c(x, y):
    f = ts.flags[m.rows[y][x]]; return 'T' if (x, y) in tr else '#' if f & 0xC0 == 0xC0 else 'u' if f & 0x40 else 'o' if f & 0x80 else '2' if f & 0x20 else '8' if f & 8 else '.'
print('    ' + ''.join(str(x % 10) for x in range(x0, x1)))
for y in range(y0, min(y1, len(m.rows))): print(f'{y:3} ' + ''.join(c(x, y) for x in range(x0, x1)))
