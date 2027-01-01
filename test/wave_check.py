#!/usr/bin/env python3
"""wave_check.py DIR PIECE ...   recordings of the CD's pieces (snes9x_run.py: snes9x_N.wav) against the CD, wave by wave: in every half second the best place in the CD's track and how alike the waves are (1 = the same; below 3000 Hz). Only for pieces whose drums are not played by the sound chip: those drums are one clean sound each, not the waves of the CD (test/drum_drift.py and tone_check.py for them)"""
import os, sys, wave
import numpy as np
def low(x, r, cut=int(os.environ.get('YS_CUT', '3000'))): n = 1 << int(np.ceil(np.log2(len(x)))); X = np.fft.rfft(x, n); f = np.fft.rfftfreq(n, 1 / r); X[(f > cut) | (f < 40)] = 0; return np.fft.irfft(X, n)[:len(x)]
D = sys.argv[1]; bad = 0; DIV = {int(l.split()[0]): int(l.split()[4]) & 127 for l in open(os.path.join(os.environ.get('YS_STREAM', os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/stream')), 'stream.txt'))}          # the chip gives 32000 values a second (the core says 32040), its pitch is a whole number
for n in map(int, sys.argv[2:]):
    g = wave.open(f'{D}/snes9x_{n}.wav'); r = 32000 * (16384 / DIV[n]) / (16384 // DIV[n]); m = np.frombuffer(g.readframes(1 << 30), '<i2').reshape(-1, 2).astype(float).mean(1); o = np.fromfile(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + f'/msu/ys-snes-{n}.pcm'), '<i2', offset=8).reshape(-1, 2).astype(float).mean(1)[:44100 * 40]
    t = np.arange(int(len(o) * r / 44100)) * 44100 / r; o = np.interp(t, np.arange(len(o)), low(o, 44100)); m = low(m, r); H = int(r // 2); N = 1 << 21; O = np.fft.rfft(o, N); E = np.concatenate([[0], np.cumsum(o * o)]); res = []
    for a in range(int(r), len(m) - H, H):
        q = m[a:a + H]; e = (q * q).sum()
        if e / H < 400: continue
        c = np.fft.irfft(O * np.conj(np.fft.rfft(q, N)), N)[:len(o) - H]; c = c / np.sqrt(e * np.maximum(E[H:len(o)] - E[:len(o) - H], 1)); k = int(c.argmax()); res.append((c[k], (k - a) / r))
    if not res: print(f'piece {n}: silent'); bad += 1; continue
    c = np.array([x[0] for x in res]); d = np.array([x[1] for x in res]); med = np.median(d); good = np.mean((np.abs(d - med) < .02) & (c > .8)); ok = good > .9; bad += not ok
    print(f'piece {n}: {"right" if ok else "WRONG"}; waves alike {np.median(c):.3f} (worst half second {c.min():.2f}), {good * 100:.0f} % of the half seconds in the right place, {med:+.2f} s into the track', flush=True)
sys.exit(bad > 0)
