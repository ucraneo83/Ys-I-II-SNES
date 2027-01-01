"""cmprec.py PIECE GAME.wav APPROVED.mp3 T_SAMPLE START_IN_PIECE   the game's recording against the approved sample (30 s from T_SAMPLE on, which begin START_IN_PIECE seconds into the CD's track): bands, course, strokes, drift"""
import os, subprocess, sys, wave, numpy as np
n, g, a, ts, t0 = int(sys.argv[1]), sys.argv[2], sys.argv[3], float(sys.argv[4]), float(sys.argv[5]); SR = 32000; SPEED = 1.00081
dec = lambda f, *x: np.frombuffer(subprocess.run(['ffmpeg', '-loglevel', 'error', *x, '-i', f, '-ac', '1', '-ar', str(SR), '-f', 's16le', '-'], capture_output=True).stdout, '<i2').astype(float)
G = dec(g); G = np.interp(np.arange(int(len(G) * SPEED) - 2) / SPEED, np.arange(len(G)), G); A = dec(a, '-ss', str(ts), '-t', '29.5'); C = np.fromfile(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + f'/msu/ys-snes-{n}.pcm'), '<i2', offset=8).reshape(-1, 2)[int(t0 * 44100):int((t0 + 29.5) * 44100)].astype(float).mean(1); C = np.interp(np.arange(int(29.5 * SR)) * 44100 / SR, np.arange(len(C)), C)
def bp(x, lo, hi): F = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / SR); F[(q < lo) | (q >= hi)] = 0; return np.fft.irfft(F, len(x))
L = 1 << 21; c = np.fft.irfft(np.fft.rfft(bp(G, 60, 1500), L) * np.conj(np.fft.rfft(bp(A, 60, 1500), L)), L)[:len(G)]; k = int(c.argmax()); print(f'the sample begins {k / SR:.3f} s into the recording'); G = G[k:k + len(A)]; m = min(len(G), len(A), len(C)); G, A, C = G[:m], A[:m], C[:m]
rms = lambda x: 20 * np.log10(np.sqrt((x ** 2).mean()) / 32768 + 1e-9); env = lambda x: np.convolve(np.abs(x), np.ones(320) / 320, 'same')[::160]; print(f'level {rms(G):.1f} dB (sample {rms(A):.1f}, CD {rms(C):.1f}), at the limit {(np.abs(G) > 32000).mean() * 100:.3f} %')
for lo, hi in ((40, 200), (200, 1000), (1000, 4000), (4000, 5300), (5300, 9000), (9000, 14000)):
    x, y, z = (env(bp(q, lo, hi)) for q in (G, A, C)); f = lambda p, q: max(np.corrcoef(p[10:-10], np.roll(q, j)[10:-10])[0, 1] for j in range(-4, 5)); print(f'{lo:5d} to {hi:5d} Hz: game against the sample {rms(bp(G, lo, hi)) - rms(G) - rms(bp(A, lo, hi)) + rms(A):+5.1f} dB, course {f(x, y):.2f}; against the CD: game {f(x, z):.2f}, sample {f(y, z):.2f}')
def lags(lo, hi, w, smooth):
    H, B = bp(G, lo, hi), bp(A, lo, hi); d = []
    if smooth: k = np.ones(smooth) / smooth; H, B = np.convolve(np.abs(H), k, 'same'), np.convolve(np.abs(B), k, 'same')
    for t in range(0, m - w * SR, SR):
        p, q = H[t:t + w * SR], B[t:t + w * SR]; p = p - p.mean(); q = q - q.mean(); r = np.fft.irfft(np.fft.rfft(p, 1 << 18) * np.conj(np.fft.rfft(q, 1 << 18))); r = np.concatenate([r[-1600:], r[:1600]]); d.append((int(r.argmax()) - 1600) / SR * 1000)
    return np.array(d)
a, b = lags(100, 1500, 2, 0), lags(6200, 14000, 2, 32); print('the recording against the sample (ms):', a.round(1).tolist()); print('the drums against the sample     (ms):', b.round(1).tolist()); print('drums against the recording, middle %.1f ms, 10/90: %s' % (np.median(b - a), np.percentile(b - a, [10, 90]).round(1).tolist()))
