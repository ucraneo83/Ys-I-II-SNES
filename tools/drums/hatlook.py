# hatlook.py PIECE   the treble strokes of a piece: how do they differ? strength, fall and colour of every one (from the recording itself above 5 kHz)
import sys, numpy as np, soundfile as sf, scipy.signal as ss; from pieces import grid; n = int(sys.argv[1]); L, st, ph = grid(n); hop = L / st
x, SR = sf.read(f'sep/t{n}_drums.wav', dtype='float32'); x = x.mean(1); mx = sf.read(f'in/t{n}.wav', dtype='float32')[0].mean(1); hp = ss.butter(4, 5000 / (SR / 2), 'high', output='sos'); X, M = ss.sosfiltfilt(hp, x), ss.sosfiltfilt(hp, mx); env = lambda q: ss.sosfiltfilt(ss.butter(2, 60 / (SR / 2), output='sos'), np.abs(q)); E, EM = env(X), env(M)
print('treble of the separated drums against the whole recording above 5 kHz: level %.4f and %.4f, alike %.2f' % (X.std(), M.std(), np.corrcoef(X, M)[0, 1]))
pk, _ = ss.find_peaks(E, height=.12 * np.percentile(E, 99.5), distance=int(.045 * SR)); F = []
for p in pk:
    if p < 2000 or p + 9000 > len(X): continue
    a = E[p]; d50, d100 = (E[p + int(v * SR)] / a for v in (.04, .08)); q = X[p - 200:p + 1400]; S = np.abs(np.fft.rfft(q * np.hanning(len(q)))) ** 2; f = np.fft.rfftfreq(len(q), 1 / SR); F.append((p, a, d50, d100, (S * f).sum() / S.sum(), S[f > 9000].sum() / S.sum()))
F = np.array(F); s = (F[:, 0] / SR - 2 - ph) / hop; pos = np.round(s).astype(int); print(len(F), 'treble strokes; off the grid by (ms) 10/50/90:', np.percentile((s - pos) * hop * 1000, [10, 50, 90]).round(1).tolist())
D = np.load(f'drums_{n}.npz'); sn = (D['p1'] + 60) / SR; bd = (D['p0'] + 60) / SR; t = F[:, 0] / SR; isn = np.array([np.abs(sn - u).min() < .03 for u in t]); ibd = np.array([np.abs(bd - u).min() < .03 for u in t])
for name, m in (('with the snare', isn), ('with the bass drum', ibd & ~isn), ('alone', ~isn & ~ibd)):
    if not m.any(): continue
    G = F[m]; print(f'  {name}: {m.sum()}; strength {np.percentile(G[:, 1] / F[:, 1].max(), [10, 50, 90]).round(2).tolist()}, left after 40 ms {np.percentile(G[:, 2], [10, 50, 90]).round(2).tolist()}, after 80 ms {np.percentile(G[:, 3], [10, 50, 90]).round(2).tolist()}, middle of the sound {np.percentile(G[:, 4], [10, 50, 90]).round(0).tolist()} Hz')
b = pos % 16; print('  alone, by sixteenth: count', np.bincount(b[~isn & ~ibd & (pos >= 0)], minlength=16).tolist()); np.save(f'hat{n}.npy', np.c_[F, isn, ibd])
