#!/usr/bin/env python3
"""win.py STATE   the map words of the window on screen, its tiles and colours, and the text variables"""
import sys
s = open(sys.argv[1], 'rb').read(); V = [s[i * 2] | s[i * 2 + 1] << 8 for i in range(32768)]; col = [s[66048 + i * 2] | s[66049 + i * 2] << 8 for i in range(512)]; ram = s[65536 + 512 + 1024 + 40:][:8192]; R = lambda a: ram[a - 0x2000]
sx = (R(0x2C37) | R(0x2C38) << 8) >> 3; sy = (R(0x2C39) | R(0x2C3A) << 8) >> 3
print('tile base $307C/D %02X%02X  map tiles $5F/60 %02X%02X count %02X%02X  text: level %d box %s inner %s cursor %02X,%02X pal %02X cols %02X w %02X h %02X  flags 80 %02X 81 %02X 4E %02X' % (R(0x307D), R(0x307C), R(0x2060), R(0x205F), R(0x205E), R(0x205D), R(0x203E), ram[0x3F:0x44].hex(' '), ram[0x46:0x48].hex(' '), R(0x2048), R(0x2049), R(0x204A), R(0x204B), R(0x204C), R(0x204D), R(0x2080), R(0x2081), R(0x204E)))
for y in range(17): print(f'{y:2}', ' '.join('....' if 0x400 <= (w := V[((y + sy) & 31) * 64 + ((x + sx) & 63)]) & 0xFFF < 0x500 and w >> 12 < 14 else f'{w:04X}' for x in range(37)))
used = {V[((y + sy) & 31) * 64 + ((x + sx) & 63)] for y in range(17) for x in range(37)}; pals = sorted({w >> 12 for w in used})
for p in pals: print('colours', f'{p:X}', ' '.join(f'{c:03X}' for c in col[p * 16:p * 16 + 16]))
for t in sorted({w & 0xFFF for w in used if not 0x400 <= w & 0xFFF < 0x500})[:14]:
    g = V[t * 16:t * 16 + 16]; print(f'tile {t:03X}', ' '.join(''.join(str((g[y] >> b & 1) | (g[y] >> 8 + b & 1) << 1 | (g[y + 8] >> b & 1) << 2 | (g[y + 8] >> 8 + b & 1) << 3) for b in range(7, -1, -1)) for y in range(8)))
print('text buffer', ram[0xC78:0xCF8].hex(' '))
