#!/usr/bin/env python3
"""stream_inc.py stream.txt OUT.inc   where the pieces lie on the cartridge: STRTAB (number, divider, bank number, address, chunks; the same for the loop) and STRBANK (banks: tools/mkrom.py puts them there)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from mkrom import STREAM_BANKS
L = [list(map(int, l.split())) for l in open(sys.argv[1])]; pos = lambda c: (c // 214, 0x8000 + c % 214 * 153); o = ['STRTAB:']
for n, first, loop, total, div in L:
    b, a = pos(first); b2, a2 = pos(loop) if loop >= 0 else (0, 0); o += [f'  .db {n}, {div}, 0', f'  .dw {b}, {a}, {total}, {b2}, {a2}, {first + total - loop if loop >= 0 else 0}']
o += ['  .db 0', 'STRBANK:']; k = -(-sum(l[3] for l in L) // 214); assert k <= len(STREAM_BANKS), 'the music does not fit'
o += ['  .db ' + ', '.join(f'${(b + 0x80) & 0xFF:02X}' for b in STREAM_BANKS[i:min(i + 16, k)]) for i in range(0, k, 16)]; open(sys.argv[2], 'w').write('\n'.join(o) + '\n')
