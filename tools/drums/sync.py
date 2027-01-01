"""sync.py PIECE GAME.wav LOOP_AT LOOP_LEN   do the drums stay in step with the recording? Every 4 s: where the deep part of the game's sound lies against the CD (the recording) and where its treble does (the drums); the difference in ms"""
import os, subprocess, sys, numpy as np
n, f, a, L_ = int(sys.argv[1]), sys.argv[2], float(sys.argv[3]), float(sys.argv[4]); SR = 32000
def bp(x, lo, hi): F = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / SR); F[(q < lo) | (q >= hi)] = 0; return np.fft.irfft(F, len(x))
G = np.frombuffer(subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', f, '-ac', '1', '-ar', str(SR), '-f', 's16le', '-'], capture_output=True).stdout, '<i2').astype(float); C = np.fromfile(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + f'/msu/ys-snes-{n}.pcm'), '<i2', offset=8).reshape(-1, 2).astype(float).mean(1); C = np.interp(np.arange(int(len(C) * SR / 44100)) * 44100 / SR, np.arange(len(C)), C)
for turn in (0, 1):
    k = np.ones(48) / 48; H, K = bp(G, 100, 1200), bp(C, 100, 1200); hg, hc = (np.convolve(np.abs(bp(x, 5000, 12000)), k, 'same') for x in (G, C)); T = 4 * SR; M = 1 << 18; at = None; R = []
    def lag(x, y, r): x = x - x.mean(); y = y - y.mean(); c = np.fft.irfft(np.fft.rfft(x, M) * np.conj(np.fft.rfft(y, M)), M); c = np.concatenate([c[-r:], c[:r]]); i = int(c.argmax()); return i - r, float(c[i] / np.sqrt((x ** 2).sum() * (y ** 2).sum()))
    c = np.fft.irfft(np.fft.rfft(H[:20 * SR], 1 << 21) * np.conj(np.fft.rfft(K[2 * SR:12 * SR], 1 << 21)), 1 << 21); at = int(c[:10 * SR].argmax()) - 2 * SR
    for u in range(2 * SR, len(G) - at - T - 2000, T):
        v = u
        while v / SR > a + L_ - 4.2: v -= round(L_ * SR)
        if v < 0 or v / SR < a and u != v: continue
        x, y = G[at + u:at + u + T], None; s = slice(at + u, at + u + T); q = slice(v, v + T); l, r = lag(H[s], K[q], 3000); m, w = lag(hg[s], hc[q], 3000); R.append((u / SR, l / 32, r, m / 32, w))
    R = np.array(R)
    if turn == 0: ok = R[:, 4] > .4; z = np.polyfit(R[ok, 0], R[ok, 3] / 1000, 1); e = R[ok, 3] / 1000 - np.polyval(z, R[ok, 0]); q_ = np.abs(e) < .01; z = np.polyfit(R[ok, 0][q_], (R[ok, 3] / 1000)[q_], 1); G = np.interp(np.arange(int(len(G) * (1 - z[0])) - 2) * (1 + z[0]), np.arange(len(G)), G); print(f'speed of the console against the CD: {1 + z[0]:.5f} (taken out)')
print('second: recording (likeness), drums (likeness), difference in ms'); [print(f'{t:6.0f}: {l:6.1f} ({r:.2f}), {m:6.1f} ({w:.2f}), {m - l:+5.1f}') for t, l, r, m, w in R]; ok = (R[:, 2] > .45) & (R[:, 4] > .4); d = (R[:, 3] - R[:, 1])[ok]; print(f'piece {n}: {ok.sum()} of {len(R)} places clear; drums against the recording: middle {np.median(d):+.1f} ms, 10/90 {np.percentile(d, [10, 90]).round(1).tolist()}; first third {np.median(d[:len(d) // 3]):+.1f}, last third {np.median(d[-(len(d) // 3):]):+.1f}')
