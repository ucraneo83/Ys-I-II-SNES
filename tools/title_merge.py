#!/usr/bin/env python3
"""title_merge.py TITLE.bin START.bin OUT.bin   the original's title out of two recordings (port/run_film.sh), as one for conv_film.py. TITLE.bin: nobody presses a button (the Goddess comes, the red letters; it waits);
START.bin: somebody has pressed RUN (the letters turn white, the relief, the words Beginning and Continue). What the disc needs for loading in between is left out. Behind it a picture for every state of the menu, for the colours:
which line is chosen (3), how bright (3), the steps of the people (2). Our third line has colours of its own: 449 = its name, 465 and 481 = the two values. OUT.txt: first picture of the pause, of the menu, how many states"""
import os, struct, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../port'); from film_look import Film
out = open(sys.argv[3], 'wb'); old = None; n = 0; rgb = lambda r, g, b: g << 6 | r << 3 | b
def put(s, col=None, sat=None):
    global old, n
    if col is None: col = s.col.astype(int).copy(); col[[449, 465, 481]] = (0, 0, 0) if n < words else (rgb(5, 5, 5), rgb(7, 7, 7), rgb(2, 2, 2))
    if sat is None and n >= words:              # each word with a set of its own, whatever set it has at the moment
        sat = s.sat.copy().astype(int).reshape(-1, 4)
        for i in range(64):
            if 140 < (sat[i, 0] & 0x3FF) - 64 < 240 and sat[i, 3] & 15 in (1, 2, 3, 4): k = sat[i, 3] & 15; j = 10 if (sat[i, 1] & 0x3FF) - 32 < 165 else 11; col[256 + j * 16:][:16] = col[256 + k * 16:][:16]; sat[i, 3] = sat[i, 3] & ~15 | j
        sat = sat.ravel()
    n += 1; c, t, v = (s.col if col is None else col).astype(int), (s.sat if sat is None else sat).astype(int), s.vram; q = bytearray(struct.pack('<2I2BH', 0x54434950, n, 0, s.vce, s.width) + struct.pack('<20H', *s.reg))
    for a, i in ((c, 0), (t, 1)): d = np.arange(len(a)) if old is None else np.flatnonzero(a != old[i]); q += struct.pack('<H', len(d)) + b''.join(struct.pack('<2H', k, a[k]) for k in d.tolist())
    d = np.arange(0x8000) if old is None else np.flatnonzero(v != old[2]); runs = [] if not len(d) else np.split(d, np.flatnonzero(np.diff(d) > 6) + 1); q += struct.pack('<I', len(runs) if len(d) < 0x7000 else 2)
    if len(d) >= 0x7000: runs = [np.array([0, 0x3FFF]), np.array([0x4000, 0x7FFF])]
    for r in runs: q += struct.pack('<2H', r[0], r[-1] - r[0] + 1) + v[r[0]:r[-1] + 1].astype('<u2').tobytes()
    q += struct.pack('<H', len(s.lines)) + s.lines.astype('<u2').tobytes() + b'\0\0'; out.write(q); old = (c.copy(), t.copy(), v.copy())
A, Z = 2002, 2716; last = None; words = 1 << 30          # (words: from this picture on the menu's words are there, our line with them)
for s in Film(sys.argv[1], 0):
    if A <= s.frame <= Z: put(s)
    if s.frame == Z: last = s.colours(s.draw()); [put(s) for _ in range(16)]; break          # (conv_film.py spreads the steps of the letters over more pictures: the last one has to be there before it waits)
pause = n; same = None
for s in Film(sys.argv[2], 0):
    if s.frame < 2150: continue
    if same is None:                            # from the picture on that looks like the one it waits with
        if (s.colours(s.draw()) == last).all(): same = s.frame
        elif s.frame > 2230: raise SystemExit('the two recordings do not meet')
        else: continue
    if 2240 < s.frame < 2390: continue          # the disc loads
    if s.frame == 2574: words = n
    if s.frame <= 2590: put(s)
    if s.frame == 2590: break
sat = s.sat.copy().reshape(-1, 4); W = [i for i in range(64) if 256 + ((int(sat[i, 0]) & 0x3FF) - 64) and int(sat[i, 3]) & 15 in (1, 2, 3, 4) and (int(sat[i, 0]) & 0x3FF) - 64 > 140]; x = lambda i: (int(sat[i, 1]) & 0x3FF) - 32
for i in W: sat[i, 3] = int(sat[i, 3]) & ~15 | (10 if x(i) < 165 else 11)
col = s.col.astype(int).copy(); menu = n + 1; PINK = (2, 3, 4)
for value in range(2):
    for row in range(3):
        for shade in range(3):
            c = col.copy(); on, off = c[256 + PINK[shade] * 16:][:16].copy(), c[256 + 16:][:16].copy(); c[256 + 160:][:16] = on if row == 0 else off; c[256 + 176:][:16] = on if row == 1 else off
            c[449] = on[6] if row == 2 else rgb(5, 5, 5); lit = rgb(7, 7, 7); c[465], c[481] = (lit, rgb(2, 2, 2)) if value == 0 else (rgb(2, 2, 2), lit); put(s, c, sat.ravel())
print(f'{n} pictures; the recordings meet at {same}; it waits at {pause}, menu from {menu}, {n - menu + 1} states; {len(W)} pieces of the two words'); open(sys.argv[3][:-4] + '.txt', 'w').write(f'{pause} {menu} {n - menu + 1}\n')
