"""loo.py PIECE [write]   is every stroke of a sound like the OTHERS of its sound (without itself in the mean)? A made-up sound falls to nothing here. write: leaves out what fails -> treble_N.npz"""
import sys, numpy as np, soundfile as sf, scipy.signal as ss
n = int(sys.argv[1]); SR = 44100; mx = sf.read(f'in/t{n}.wav', dtype='float32')[0].mean(1); hp = ss.butter(6, 3500 / (SR / 2), 'high', output='sos'); y = np.concatenate([ss.sosfiltfilt(hp, mx), np.zeros(SR)]); T = dict(np.load(f'treble_{n}.npz')); names = [str(a) for a in T['names']]; f = np.zeros(len(y)); WL = 3000
for k in range(len(names)):
    w = T[f'w{k}']
    for a, g in zip(T[f'p{k}'], T[f'g{k}']): f[a:a + len(w)] += g * w
r = y - f; out = []; rng = np.random.default_rng(1)
for k in range(len(names)):
    w = T[f'w{k}'][:WL]; P, G = T[f'p{k}'], T[f'g{k}']; Q = np.stack([r[a:a + WL] + g * w for a, g in zip(P, G)]); S = (Q * G[:, None]).sum(0); v = []
    for q, g in zip(Q, G): o = S - g * q; v.append(float((q * o).sum() / (np.linalg.norm(q) * np.linalg.norm(o) + 1e-9)))
    Z = np.stack([r[a:a + WL] for a in rng.integers(4000, len(mx) - 9000, 400)]); ch = np.percentile((Z @ S) / (np.linalg.norm(Z, axis=1) * np.linalg.norm(S)), 98); v = np.array(v); ok = v > max(.12, ch); real = np.median(v) > .25; print(f'{names[k]}: {len(P)} strokes, like the others {np.percentile(v, [10, 50, 90]).round(2).tolist()}, by chance up to {ch:.2f} -> {"real, " + str(int((~ok).sum())) + " strokes out" if real else "NOT REAL"}')
    if k < 2: out.append(k)
    elif real: T[f'p{k}'], T[f'g{k}'] = P[ok], G[ok]; out.append(k)
if len(sys.argv) > 2:
    N = dict(names=[names[k] for k in out], A=T['A'])
    for j, k in enumerate(out):
        for c in 'wpg': N[f'{c}{j}'] = T[f'{c}{k}']
    np.savez(f'treble_{n}.npz', **N); print('written:', N['names'])
