"""cmpcd.py PIECE GAME.wav [GAME.wav ...]   recordings of the game against the CD's track, both from the piece's first sound on: speed, level, and per band how much is there (dB, the whole's level taken out) and how alike the course is"""
import os, subprocess, sys, numpy as np
n = int(sys.argv[1]); SR = 32000
def bp(x, lo, hi): F = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / SR); F[(q < lo) | (q >= hi)] = 0; return np.fft.irfft(F, len(x))
C = np.fromfile(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + f'/msu/ys-snes-{n}.pcm'), '<i2', offset=8).reshape(-1, 2).astype(float).mean(1); C = np.interp(np.arange(int(len(C) * SR / 44100)) * 44100 / SR, np.arange(len(C)), C); rms = lambda x: 20 * np.log10(np.sqrt((x ** 2).mean()) / 32768 + 1e-9); env = lambda x: np.convolve(np.abs(x), np.ones(320) / 320, 'same')[::160]
for f in sys.argv[2:]:
    G = np.frombuffer(subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', f, '-ac', '1', '-ar', str(SR), '-f', 's16le', '-'], capture_output=True).stdout, '<i2').astype(float); R = 3200; L = 1 << 19     # where the CD begins in the recording, and at what speed: the whole recording at once (short pieces of music that repeats fit in several places), 80 to 1200 Hz
    low = lambda x: np.interp(np.arange(int(len(x) * R / SR)) * SR / R, np.arange(len(x)), bp(x, 80, 1200)); H = low(G); K = low(C[:len(G) + SR]); FH = np.fft.rfft(H, L); fit = lambda v: max((c.max(), v, int(c.argmax()) * SR / R) for c in [np.fft.irfft(FH * np.conj(np.fft.rfft(np.interp(np.arange(int(len(K) * v)) / v, np.arange(len(K)), K)[:len(H) - 6 * R], L)), L)[:6 * R]])
    top = max(fit(v) for v in np.arange(.9980, 1.0016, .0001)); top = max(fit(v) for v in np.arange(top[1] - .0001, top[1] + .0001, .00001)); z = top[1:]; rival = max(fit(v)[0] for v in (z[0] - .002, z[0] + .002)) / top[0]
    m = min(len(C), int((len(G) - z[1]) / z[0])) - SR; g = np.interp(z[0] * np.arange(m) + z[1], np.arange(len(G)), G); c = C[:m]; a = SR; g, c = g[a:], c[a:]
    print(f'piece {n}, {"/".join(f.split("/")[-3:-1])}: begins {z[1] / SR:.2f} s in, speed {z[0]:.5f}, the next best fit {rival:.2f} of it; level {rms(g):.1f} dB (CD {rms(c):.1f}), at the limit {(np.abs(G) > 32000).mean() * 100:.3f} %'); o = []
    for u, v in ((40, 200), (200, 1000), (1000, 2500), (2500, 4000), (4000, 6000), (6000, 9000), (9000, 14000)): x, y = bp(g, u, v), bp(c, u, v); e, h = env(x), env(y); o.append(f'{u}-{v}: {rms(x) - rms(g) - rms(y) + rms(c):+5.1f} dB, {max(np.corrcoef(e[10:-10], np.roll(h, j)[10:-10])[0, 1] for j in range(-4, 5)):.2f}')
    print('   ' + ' | '.join(o))
