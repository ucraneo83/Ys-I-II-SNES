# the grid of a piece: how many steps in a loop, and where the first lies (checked with 3 and 5: 576 / .070, 416 / .035)
import sys, numpy as np, soundfile as sf, scipy.signal as ss
from pieces import P; one = {8: 83.406, 9: 91.409, 10: 60.547, 11: 63.054, 12: 66.942, 13: 56.354, 14: 88.315, 15: 81.099, 16: 100.763, 20: 222.057, **{n: q[1] for n, q in P.items()}}
for n in map(int, sys.argv[1:]):
    x, sr = sf.read(f'in/t{n}.wav', dtype='float32'); x = x.mean(1); L = one[n]
    # exact loop: the part after one loop against the beginning
    k = int(L * sr); q = x[:4 * sr]; r = x[k - 2000:k + 4 * sr + 2000]; m = min(len(q), len(r) - 4000); q = q[:m]; c = ss.fftconvolve(r, q[::-1], 'valid'); g = int(c.argmax()); Lx = (k - 2000 + g) / sr; t = r[g:g + m]; s = np.corrcoef(q, t)[0, 1]
    H = 128; f, _, S = ss.stft(x, sr, nperseg=1024, noverlap=1024 - H); E = np.log(1e-4 + np.abs(S)); res = []
    for lo, hi in ((40, 150), (1500, 5000), (6000, 15000)):
        b = E[(f > lo) & (f < hi)]; d = np.maximum(0, b[:, 2:] - b[:, :-2]).mean(0); d -= ss.medfilt(d, 101); res.append(np.maximum(d, 0))
    T = np.arange(len(res[0])) * H / sr + H / sr; out = []
    for name, d in zip(('low', 'mid', 'high'), res):
        w = d ** 1.5; sc = []
        for N in range(int(L / .20), int(L / .075) + 1):
            z = (w * np.exp(-2j * np.pi * T * N / Lx)).sum() / w.sum(); sc.append((abs(z), N, (np.angle(z) / (-2 * np.pi) % 1) * Lx / N))
        sc.sort(reverse=True); out.append(name + ' ' + ', '.join(f'{N} ({a:.2f}, {p:.3f})' for a, N, p in sc[:4]))
    print(f'{n}: loop {Lx:.4f} s like the beginning {s:.2f}\n   ' + '\n   '.join(out))
