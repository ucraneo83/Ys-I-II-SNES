#!/usr/bin/env python3
"""brm.py IN.brm OUT.bin   the original's saved games (console backup memory, files YS.DATA.nn) as our battery memory (src/menu.asm)"""
import sys
d = open(sys.argv[1], 'rb').read(); o = bytearray(8192); q = 16; names = []
def slot(n, data):
    s = 0x5953
    for b in data: s = (s + b) & 0xFFFF; s = s >> 8 | (s & 255) << 8
    o[n * 64:n * 64 + 45] = data; o[n * 64 + 46:n * 64 + 50] = s.to_bytes(2, 'little') + (s ^ 0xFFFF).to_bytes(2, 'little')
while q + 16 < len(d) and (n := d[q] | d[q + 1] << 8):
    if d[q + 6:q + 14] == b'YS.DATA.' and n == 61: k = int(d[q + 14:q + 16]); slot(k, d[q + 16:q + 61]); names.append(k)
    q += n
open(sys.argv[2], 'wb').write(o); print('saved games', names)
