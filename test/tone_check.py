#!/usr/bin/env python3
"""tone_check.py DIR PIECE ...   recordings of the CD's pieces (snes9x_run.py) against the CD: how strong are the parts of the sound, from the bass to the cymbals (dB, bass = 0)? wave_check.py only hears what lies below 3000 Hz.
WRONG: more than 4 dB missing between 1000 Hz and 0.4 of the rate the piece is stored with"""
import os, sys, wave, numpy as np
H = os.environ.get('YS_HOME', os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '')); D = sys.argv[1]; DIV = {int(l.split()[0]): int(l.split()[4]) & 127 for l in open(os.environ.get('YS_STREAM', H + '/stream') + '/stream.txt')}; bad = 0
def spec(x, q, B): N = int(q * .09) // 2 * 2; w = np.hanning(N); S = np.mean([np.abs(np.fft.rfft(x[i:i + N] * w)) ** 2 for i in range(0, len(x) - N, N // 2)], 0) / (w ** 2).sum() / q; f = np.fft.rfftfreq(N, 1 / q); return np.array([S[(f >= a) & (f < b)].sum() + 1e-9 for a, b in B])
for n in map(int, sys.argv[2:]):
    r = 128000 / DIV[n]; top = .4 * r; mid = min(2000, (1000 + top) / 2) if top < 2400 else 2000; B = [(60, 250), (250, 1000), (1000, mid), (mid, top), (top, 5000), (5000, 10000)]
    g = wave.open(f'{D}/snes9x_{n}.wav'); q = g.getframerate(); m = np.frombuffer(g.readframes(1 << 30), '<i2').reshape(-1, 2).astype(float).mean(1)[q:]; o = np.fromfile(f'{H}/msu/ys-snes-{n}.pcm', '<i2', offset=8).reshape(-1, 2).astype(float).mean(1)[44100:]
    k = min(len(m) / q, len(o) / 44100); d = 10 * np.log10(spec(m[:int(k * q)], q, B) / spec(o[:int(k * 44100)], 44100, B)); d -= d[0]; ok = min(d[2:4]) > -4; bad += not ok
    print(f'piece {n}: {"right" if ok else "WRONG"}; 250-1000-{mid:.0f}-{top:.0f} Hz: {d[1]:+.1f} {d[2]:+.1f} {d[3]:+.1f} dB, above (not stored) {d[4]:+.1f}, 5000-10000 Hz {d[5]:+.1f}')
sys.exit(bad > 0)
