"""introfit.py PIECE A   (Linux) how strong and where are the sounds of the beginning really? each sound's strokes rendered on their own by the chip, then all together fitted to the recording, with a shift for each; whole and by band"""
import os, subprocess, sys, numpy as np
n, a = int(sys.argv[1]), float(sys.argv[2]); O = os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + f'/drums/{n}/'); os.chdir(O); L = [tuple(map(int, l.split())) for l in open('i.txt')]; head = [q for q in L if q[0] <= 0]; T = int((a - 2.1) * 44100); reg = {}; groups = {}; cur = []
for q in L:                                                             # (each sound of the beginning has a voice of its own)
    if q[0] <= 0: continue
    if q[1] == 0x5C: continue
    v = q[2].bit_length() - 1 if q[1] == 0x4C else q[1] >> 4; groups.setdefault(v, []).append(q)
R = {}
for s, ev in groups.items():
    open('f.txt', 'w').write(''.join('%d %d %d\n' % q for q in head + ev)); subprocess.run([os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/notes2/dspplay'), 'ram.bin', 'f.txt', str(int(a + 2)), 'f.s16'], check=True); D = np.fromfile('f.s16', '<i2').reshape(-1, 2).astype(float).mean(1); R[s] = np.interp(np.arange(T + 400) * 32000 / 44100, np.arange(len(D)), D)
c = np.fromfile(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + f'/msu/ys-snes-{n}.pcm'), '<i2', offset=8, count=(T + 400) * 2).reshape(-1, 2).astype(float).mean(1); f = np.fft.rfftfreq(len(c), 1 / 44100); bp = lambda x, lo, hi: np.fft.irfft(np.fft.rfft(x) * ((f >= lo) & (f < hi)), len(x))
for lo, hi in ((30, 16000), (30, 150), (150, 600), (600, 3500), (3500, 12000)):
    C = bp(c, lo, hi)[:T]; B = {s: bp(r, lo, hi) for s, r in R.items()}; lag = {s: -7 for s in B}
    for _ in range(3):
        for s in B:
            best = None
            for k in range(-90, 91, 3 if hi < 700 else 1 if abs(lag[s]) < 20 and hi > 5000 else 3):
                M = np.stack([np.roll(B[u], k if u == s else lag[u])[:T] for u in B], 1); G = np.linalg.solve(M.T @ M, M.T @ C); e = ((C - M @ G) ** 2).sum()
                if best is None or e < best[0]: best = (e, k, G)
            lag[s] = best[1]
    print(f'{lo}-{hi} Hz: ' + ', '.join(f'sound {s}: strength {g:.2f}, moved {lag[s]}' for s, g in zip(B, best[2])), f'; explained {1 - best[0] / (C ** 2).sum():.2f}', flush=True)
