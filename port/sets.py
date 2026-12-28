#!/usr/bin/env python3
"""The sprite classes of a saved state and the sprite sets of all scenes: sets.py DISC STATE"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../tools')
from ysscenes import *
s = open(sys.argv[2], 'rb').read(); ram = s[65536 + 512 + 1024 + 40:][:8192]; R = lambda a: ram[a - 0x2000]
for c in range(8): print(f'class {c}: pattern base {R(0x2E4C + c) | R(0x2E54 + c) << 8:04X} table {R(0x2E5C + c) | R(0x2E64 + c) << 8:04X} colours {R(0x2E6C + c):02X}')
print('blocks', [f'{ram[0x0C63 + k]:02X}' for k in range(6)], 'mask page', f'{R(0x364A):02X}', 'palette buffer used', [k for k in range(32) if any(ram[0x1C00 + k * 32:0x1C20 + k * 32])])
disc = open(sys.argv[1], 'rb').read(); T = scene_table(disc); A = {}; seen = {}
for i, (f, k) in enumerate(T):
    if not playable(T, i): continue
    a = A.setdefault(f, Area(disc, f)); sc = Scene(a, k); d = sc.sprites
    if d & 0x8000 or d == 0: print('scene', i, 'no sprites', hex(d)); continue
    w = [a.u(d + 2 * j) for j in range(4)]; key = (f, d)
    if key in seen: continue
    size = a.od[w[2]] | a.od[w[2] + 1] << 8; np = a.ev[w[1]]
    seen[key] = size; print(f'scene {i:2} file {f:02X} set {d:04X} table {w[0]:04X} palettes {np} at {w[1]:04X} pictures {w[2]:04X} bytes {size} = {size // 128} cells, xor {w[3]:04X}')
print('largest', max(seen.values()) // 128, 'cells; all sets', sum(seen.values()), 'bytes')
