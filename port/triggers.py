#!/usr/bin/env python3
"""triggers.py [ROUTINE ...]   which scene and cells start this routine (hex) when he stands there or arrives there? Without: all"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../tools')
from ysscenes import *
disc = open(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/reference/ys_pce_data.bin'), 'rb').read(); code(Area(disc, 14), 0x6000, 1); T = scene_table(disc); A = {}
want = {int(x.split(':')[-1], 16) for x in sys.argv[1:]}
for i, (f, k) in enumerate(T):
    if not playable(T, i): continue
    s = Scene(A.setdefault(f, Area(disc, f)), k)
    for j, t in enumerate(s.trig):
        if not want or t[4] in want or t[5] in want: print(f'scene {i} file {f:02X} trigger {j}: cell {t[0]},{t[1]} size {t[2]}x{t[3]} stands {t[4]:04X} arrives {t[5]:04X}')
