"""join.py PIECE ...   the whole piece, from the track's beginning to 2 s into the second pass, as in/tN.wav and sep/tN_drums.wav: the beginning (tNi) and the loop's excerpt (tN, kept as tNl) were separated on their own; joined where both
have the same music. Pieces joined like this stand in pieces.WHOLE; their strokes then need no intro.py and introdo.py"""
import os, sys, numpy as np, soundfile as sf; from pieces import CUT
for n in map(int, sys.argv[1:]):
    a, L, st, ph = CUT[n]; SR = 44100
    for f in (f'in/t{n}.wav', f'sep/t{n}_drums.wav'):
        k = f.replace(f't{n}', f't{n}l')
        if not os.path.exists(k): os.replace(f, k)
    for d, s, sub in (('in', '', 'PCM_16'), ('sep', '_drums', 'FLOAT')):
        i, _ = sf.read(f'{d}/t{n}i{s}.wav', dtype='float32'); l, _ = sf.read(f'{d}/t{n}l{s}.wav', dtype='float32'); at = int((a - 2) * SR); u, v = int((a - 1) * SR), int((a + 1) * SR); w = np.zeros((at + len(l), 2), np.float32); w[at:] = l; r = np.clip((np.arange(len(w)) - u) / (v - u), 0, 1)[:, None].astype(np.float32); q = np.zeros_like(w); m = min(len(i), len(w)); q[:m] = i[:m]
        both = np.corrcoef(q[u:v].mean(1), w[u:v].mean(1))[0, 1]; w = w * r + q * (1 - r); sf.write(f'{d}/t{n}{s}.wav', w, SR, subtype=sub); print(f'{n} {d}: {len(w) / SR:.1f} s; where they meet the two are alike {both:.3f}; level of the beginning {np.sqrt((w[:at] ** 2).mean()):.3f}, of the loop {np.sqrt((w[at:] ** 2).mean()):.3f}')
