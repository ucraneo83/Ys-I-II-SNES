"""missing.py PIECE [SHOW]   what treble of the separated drums is not in ours (treble_N.npz): per half second of the loop, how far ours lies below; the strongest strokes that are missing, and which of them are alike"""
import sys, numpy as np, soundfile as sf, scipy.signal as ss, scipy.fft as F; from pieces import grid
n = int(sys.argv[1]); show = int(sys.argv[2]) if len(sys.argv) > 2 else 24; L, st, ph = grid(n); hop = L / st; SR = 44100; hp = ss.butter(6, 5500 / (SR / 2), 'high', output='sos'); d = ss.sosfiltfilt(hp, sf.read(f'sep/t{n}_drums.wav', dtype='float32')[0].mean(1)); T = np.load(f'treble_{n}.npz'); f = np.zeros(len(d) + SR)
for k in range(len(T['names'])):
    w = T[f'w{k}']
    for a, g in zip(T[f'p{k}'], T[f'g{k}']): f[a:a + len(w)] += g * w
f = ss.sosfiltfilt(hp, f[:len(d)]); H = SR // 2; m = len(d) // H; e = lambda q: np.sqrt((q[:m * H].reshape(m, H) ** 2).mean(1)); a, b = e(d), e(f); ref = np.median(a); z = 20 * np.log10((b + ref * .05) / (a + ref * .05))
print(f'piece {n}: ours against the separated drums above 5.5 kHz, all {10 * np.log10((f ** 2).mean() / (d ** 2).mean()):.1f} dB; half seconds more than 6 dB short:', [f'{i / 2 - 2:.1f}' for i in np.flatnonzero(z < -6) if a[i] > .5 * ref])
env = lambda q: ss.sosfiltfilt(ss.butter(2, 30 / (SR / 2), output='sos'), np.abs(q)); E = env(d) - env(f); pk, _ = ss.find_peaks(E, height=.25 * np.percentile(env(d), 99.5), distance=int(.05 * SR)); pk = pk[(pk > 3000) & (pk < len(d) - 20000)]; o = pk[np.argsort(-E[pk])]; K = 6000
if len(o) > 1:
    W = np.stack([d[max(0, p - 1500):max(0, p - 1500) + K] for p in o[:80]]); Q = F.rfft(W, 16384); Q /= np.linalg.norm(Q, axis=1, keepdims=True); R = np.array([F.irfft(Q * np.conj(q), 16384).max(1) * 8192 for q in Q]); np.fill_diagonal(R, 0)
    for i, p in enumerate(o[:show]): a_ = np.maximum(env(d[p:p + 30000]), 0); t = p / SR - 2; print(f'   {t:6.2f} s, step {(t - ph) / hop % 16:4.1f}, missing {E[p] / np.percentile(env(d), 99.5):.2f} of a strong stroke, left after 0.1/0.3 s {a_[4410] / a_[0]:.2f}/{a_[13230] / a_[0]:.2f}, best partner {R[i].max():.2f} at {o[R[i].argmax()] / SR - 2:.2f} s')
