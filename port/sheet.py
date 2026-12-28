#!/usr/bin/env python3
"""sheet.py OUT.png COLUMNS FILE...   pictures side by side"""
import sys
from PIL import Image
im = [Image.open(f).convert('RGB') for f in sys.argv[3:]]; c = int(sys.argv[2]); w, h = im[0].size; s = Image.new('RGB', (c * (w + 4), (len(im) + c - 1) // c * (h + 4)), (60, 60, 60))
for i, x in enumerate(im): s.paste(x, (i % c * (w + 4), i // c * (h + 4)))
s.save(sys.argv[1]); print(len(im), (w, h))
