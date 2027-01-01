#!/usr/bin/env python3
"""drum_drift.py PIECE GAME.wav [PIECE GAME.wav ...]   do the drums keep step with the music? The recording of the game (a minute or more, from the piece's beginning) is laid over the CD's track by its music (80 to 1200 Hz), then every 6 s
the treble (6 to 9 kHz: the drums) is compared with the CD's: how many ms it is off, and whether that grows. Exit 1 if a piece drifts (0.3 ms a second, that is 18 ms a minute) or lies more than 25 ms beside the music"""
import os, sys, wave, numpy as np
R = 3200; L = 1 << 19; bad = 0
def band(x, r, lo, hi): F = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / r); F[(q < lo) | (q >= hi)] = 0; return np.fft.irfft(F, len(x))
def low(x, r): y = band(x, r, 80, 1200); return np.interp(np.arange(int(len(y) * R / r)) * r / R, np.arange(len(y)), y)
def course(x, r, at): e = np.cumsum(np.r_[0, np.abs(band(x, r, 6000, 9000))]); p = at(np.arange(int(SEC * 1000)) / 1000) * r; i = lambda u: np.interp(u, np.arange(len(e)), e); return i(p + r * .004) - i(p)
def lag(a, b, M=150): a = a - a.mean(); b = b - b.mean(); return max((float((a[M:-M] * b[M + k:len(b) - M + k]).sum() / np.sqrt((a[M:-M] ** 2).sum() * (b[M:-M] ** 2).sum() + 1e-9)), k) for k in range(-M, M + 1))
for n, f in zip(sys.argv[1::2], sys.argv[2::2]):
    w = wave.open(f); r = w.getframerate(); G = np.frombuffer(w.readframes(r * 75), '<i2').reshape(-1, 2).mean(1); C = np.fromfile(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + f'/msu/ys-snes-{n}.pcm'), '<i2', offset=8).reshape(-1, 2)[:44100 * 75].astype(float).mean(1)
    H, K = low(G, r), low(C, 44100); FH = np.fft.rfft(H, L)
    def fit(v): c = np.fft.irfft(FH * np.conj(np.fft.rfft(np.interp(np.arange(int(len(K) * v)) / v, np.arange(len(K)), K)[:len(H) - 6 * R], L)), L)[:6 * R]; return c.max(), v, int(c.argmax()) / R
    top = max(fit(v) for v in np.arange(.9980, 1.0016, .0001)); _, v, o = max(fit(v) for v in np.arange(top[1] - .0001, top[1] + .0001, .00001)); SEC = min(len(C) / 44100, (len(G) / r - o) / v) - .1; c, g = course(C, 44100, lambda t: t), course(G, r, lambda t: o + v * t)
    q = [(k / 1000 + 3, *lag(c[k:k + 6000], g[k:k + 6000])) for k in range(0, len(c) - 6000, 6000)]; ok = [(t, d) for t, a, d in q if a > .35]; t, d = np.array(ok or [(0, 999)], float).T
    s = np.median([(d[j] - d[i]) / (t[j] - t[i]) for i in range(len(d)) for j in range(i + 1, len(d))]) if len(d) > 4 else 99.; m = np.median(d); no = abs(s) > .3 or abs(m) > 25 or len(d) < 5; bad += no
    print(f'piece {n}: {"WRONG" if no else "right"}; the drums lie {m:+.0f} ms beside the music, {s:+.2f} ms more every second ({len(d)} of {len(q)} places clear): {" ".join(f"{x:+.0f}" for x in d)}', flush=True)
sys.exit(bad > 0)
