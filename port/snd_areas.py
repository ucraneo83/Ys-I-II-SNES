#!/usr/bin/env python3
"""snd_areas.py OUT_DIR   the sound tables of every area, from the disc: FF.bin = the area's 32 KB, FF.tab = songs, waves, envelopes, pitch, modulation, drums (what $80:59E2
hands to the console's sound driver); prints which numbers an area has (the others point at an empty one)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../tools')
from ysscenes import *
disc = open(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/reference/ys_pce_data.bin'), 'rb').read(); T = scene_table(disc); O = sys.argv[1]; seen = {}
for f in sorted({f for f, _ in T}):
    a = Area(disc, f); e = a.ev; u = a.u; p = u(0); t = [u(p + 2 * k) for k in range(6)]; at = lambda x: x - 0x8000 + 0x4000           # window 4 and 5 = banks 85, 86 = the second half
    s = at(t[0]); n = 0; heads = []
    while n < 0x60 and (not heads or s + n * 2 < min(at(h) for h in heads)): heads.append(u(s + n * 2)); n += 1
    empty = max(set(heads), key=heads.count); have = [k for k, h in enumerate(heads) if h != empty]
    open(f'{O}/{f:02X}.bin', 'wb').write(bytes(e[:0x8000])); open(f'{O}/{f:02X}.tab', 'w').write(' '.join(f'{x:04X}' for x in t) + '\n' + ' '.join(f'{k:02X}' for k in have) + '\n')
    print(f'{f:02X} tables {" ".join(f"{x:04X}" for x in t)} n {n} has', ' '.join(f'{k:02X}' for k in have))
