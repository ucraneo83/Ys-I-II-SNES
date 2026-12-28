"""film_true.py FILM.bin PPM_DIR [SHEET.png]   my reconstruction of the original's cutscenes (film_look.py, what everything else is compared with) against the emulator's own video output"""
import glob, os, re, sys, numpy as np
from PIL import Image
from film_look import Film
S = {int(re.findall(r'(\d+)', os.path.basename(f))[-1]): f for f in glob.glob(sys.argv[2] + '/*.ppm')}; S = {k: v for k, v in S.items() if k > 0}; good = 0; bad = []; rows = []; off = {}; e = np.arange(8) * 255 // 7
for s in Film(sys.argv[1], 0):
    if s.frame not in S: continue
    o = np.round(np.array(Image.open(S[s.frame]).convert('RGB')) / 255 * 7).astype(int); c = s.colours(s.draw()); m = np.stack([c >> 3 & 7, c >> 6 & 7, c & 7], 2); best = None
    if not m.any() and not o.any(): good += 1; continue
    for dy in range(-3, 4):                   # where the two pictures lie on each other
        for dx in ([off[s.width][0]] if s.width in off else range(-12, 13)):
            if s.width in off and dy != off[s.width][1]: continue
            H, W = m.shape[:2]; h, w = o.shape[:2]; y0, y1, x0, x1 = max(0, dy), min(h, H + dy), max(0, dx), min(w, W + dx)
            d = (o[y0:y1:1, x0:x1] != m[y0 - dy:y1 - dy, x0 - dx:x1 - dx]).any(-1); rest = int((o > 0).any(-1).sum() - (o[y0:y1, x0:x1] > 0).any(-1).sum()); n = int(d.sum()) + rest
            if best is None or n < best[0]: best = (n, dx, dy)
    if s.width not in off and best[0] < 300: off[s.width] = best[1:]
    if best[0] == 0: good += 1
    else:
        bad.append((s.frame, best)); (rows.append(np.hstack([np.pad(x, ((0, 270 - x.shape[0]), (0, 400 - x.shape[1]), (0, 0))) for x in (o[:270, :400], m[:270, :400])])) if len(rows) < 6 else None)
print(f'{good} of {good + len(bad)} pictures as the emulator shows them; place of the picture by width: {off}; others: {bad[:12]}')
if rows and len(sys.argv) > 3: Image.fromarray((np.vstack(rows) * 36).astype(np.uint8)).save(sys.argv[3])
