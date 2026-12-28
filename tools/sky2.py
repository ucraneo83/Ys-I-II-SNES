#!/usr/bin/env python3
"""sky2.py DISC BUILD   Ys II, scene 30: the three skies (by the story) behind the landscape, 40 x 24 cells each, as tiles and map words for the SNES. They go behind the sounds: bank $E9, each 256 tiles + 960 words (src/unseen.asm)"""
import os, struct, sys; os.environ['YS_BOOK'] = '2'
from ysscenes import *
disc, B = open(sys.argv[1], 'rb').read(), sys.argv[2]; a = Area(disc, 0x46); e = a.ev; T = scene_table(disc); t = TileSet(a, Scene(a, T[30][1]).tiles); out = b''
for k in range(3):
    p, g = a.u(0x689F + k * 2), a.u(0x68F0 + k * 2); w = [a.u(p + i * 2) for i in range(960)]
    gfx = bytes(t.gfx)[0xA0 * 32:] if k == 2 else bytes(a.unpack(g)); n = max(x & 0xFFF for x in w) - 0x100 + 1; assert min(x & 0xFFF for x in w) >= 0x100 and n * 32 <= len(gfx) and n <= 256, (k, n, len(gfx))
    pal = {3: 3, 4: 3, 5: 3, 6: 4}; out += gfx[:n * 32].ljust(8192, b'\0') + struct.pack('<960H', *(0x300 + (x & 0xFFF) - 0x100 | pal[x >> 12] << 10 for x in w)); print(f'sky {k}: {n} tiles, colour sets {sorted({x >> 12 for x in w})}', end='; ')
s = open(B + '/sound.img', 'rb').read(); assert len(s) <= 0x48000; open(B + '/sound.img', 'wb').write(s.ljust(0x48000, b'\0') + out); print(len(out), 'bytes')
