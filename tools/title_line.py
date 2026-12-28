#!/usr/bin/env python3
"""title_line.py DATA.bin OUT.png   our line of the title menu (NPC STEPS ORIGINAL CALM, 200 x 8 dots) in the letters of the original's status area"""
import os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from conv_ui import unpack, dots; from ysmap import area_file; from PIL import Image
P = unpack(area_file(open(sys.argv[1], 'rb').read(), 9), 0x103E); line = np.zeros((8, 200), np.uint8)
def tile(c): return 461 + ord(c) - 65 if c < 'D' else 465 + ord(c) - 68          # (as in conv_ui.py)
for x, word in ((0, 'NPC STEPS'), (80, 'ORIGINAL'), (152, 'CALM')):
    for i, c in enumerate(word):
        if c != ' ': n = tile(c) - 256; line[:, x + i * 8:x + i * 8 + 8] = np.where(np.array(dots(P[n * 32:n * 32 + 32])) > 0, 255, 0)
Image.fromarray(line).save(sys.argv[2])
