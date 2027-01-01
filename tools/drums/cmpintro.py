"""cmpintro.py PIECE SECONDS A.wav B.wav   the piece's first seconds in two recordings of the game against the CD"""
import os, subprocess, sys, numpy as np
n, T = int(sys.argv[1]), float(sys.argv[2]); SR = 32000; SPEED = 1.00081; dec = lambda f: np.frombuffer(subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', f, '-ac', '1', '-ar', str(SR), '-f', 's16le', '-'], capture_output=True).stdout, '<i2').astype(float)
C = np.fromfile(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + f'/msu/ys-snes-{n}.pcm'), '<i2', offset=8, count=int(44100 * T) * 2).reshape(-1, 2).astype(float).mean(1); C = np.interp(np.arange(int(T * SR)) * 44100 / SR, np.arange(len(C)), C)
def bp(x, lo, hi): F = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / SR); F[(q < lo) | (q >= hi)] = 0; return np.fft.irfft(F, len(x))
env = lambda x: np.convolve(np.abs(x), np.ones(320) / 320, 'same')[::160]; rms = lambda x: 20 * np.log10(np.sqrt((x ** 2).mean()) + 1e-9)
for f in sys.argv[3:]:
    G = dec(f)[:int((T + 5) * SR)]; G = np.interp(np.arange(int(len(G) * SPEED) - 2) / SPEED, np.arange(len(G)), G); L = 1 << 20; c = np.fft.irfft(np.fft.rfft(bp(G, 60, 1500), L) * np.conj(np.fft.rfft(bp(C, 60, 1500), L)), L)[:4 * SR]; k = int(c.argmax()); G = G[k:k + len(C)]; print(f'{f.split("/")[-2]}: begins after {k / SR:.2f} s, level against the CD {rms(G) - rms(C[:len(G)]):+.1f} dB;', '; '.join(f'{lo}-{hi} Hz: course {np.corrcoef(env(bp(G, lo, hi))[5:-5], env(bp(C[:len(G)], lo, hi))[5:-5])[0, 1]:.2f}, {rms(bp(G, lo, hi)) - rms(G) - rms(bp(C[:len(G)], lo, hi)) + rms(C):+.1f} dB' for lo, hi in ((40, 200), (200, 1000), (1000, 4000), (4000, 5300), (5300, 9000), (9000, 14000))))
    H = {b: (bp(G, *b), bp(C[:len(G)], *b)) for b in ((100, 1500), (40, 120), (3500, 5300), (6200, 14000))}
    for b, (g, c) in H.items():
        d = []
        for t in np.arange(0, T - 1.6, .8):
            p, q = (np.convolve(np.abs(z[int(t * SR):int((t + 1.6) * SR)]), np.ones(32) / 32, 'same') if b[0] > 3000 else z[int(t * SR):int((t + 1.6) * SR)] for z in (g, c)); p = p - p.mean(); q = q - q.mean(); r = np.fft.irfft(np.fft.rfft(p, 1 << 17) * np.conj(np.fft.rfft(q, 1 << 17))); r = np.concatenate([r[-1200:], r[:1200]]); d.append(round((int(r.argmax()) - 1200) / SR * 1000, 1))
        print(f'   {b[0]}-{b[1]} Hz against the CD (ms):', d)
