"""steady.py PIECE STEADY DROP MIN1   the steady hi-hat (sound STEADY): looks at the gaps of one stroke between two others and fills those the recording has; sound DROP out; strokes of 'hat 1' less than MIN1 like the others out"""
import sys, numpy as np, soundfile as sf, scipy.signal as ss
n, st_, drop, m1 = int(sys.argv[1]), sys.argv[2], sys.argv[3], float(sys.argv[4]); SR = 44100; from pieces import grid; hop = grid(n)[0] / grid(n)[1] * SR; mx = sf.read(f'in/t{n}.wav', dtype='float32')[0].mean(1); hp = ss.butter(6, 3500 / (SR / 2), 'high', output='sos'); y = np.concatenate([ss.sosfiltfilt(hp, mx), np.zeros(SR)]); T = dict(np.load(f'treble_{n}.npz')); names = [str(a) for a in T['names']]; X = {a: [T[f'w{k}'], T[f'p{k}'], T[f'g{k}']] for k, a in enumerate(names)}; X.pop(drop, None); WL = 3000
def build(): 
    f = np.zeros(len(y))
    for w, P, G in X.values():
        for a, g in zip(P, G): f[a:a + len(w)] += g * w
    return f
r = y - build(); w, P, G = X['hat 1']; Q = np.stack([r[a:a + WL] + g * w[:WL] for a, g in zip(P, G)]); S = (Q * G[:, None]).sum(0); v = np.array([(q * (S - g * q)).sum() / (np.linalg.norm(q) * np.linalg.norm(S - g * q)) for q, g in zip(Q, G)]); X['hat 1'] = [w, P[v > m1], G[v > m1]]; print('hat 1:', len(P), '->', int((v > m1).sum())); r = y - build()
w, P, G = X[st_]; o = np.argsort(P); P, G = P[o], G[o]; d = np.diff(P) / hop; print(f'{st_}: steps between strokes (sixteenths):', dict(zip(*[a.tolist() for a in np.unique(np.round(d).astype(int), return_counts=True)])), '| off the beat by at most %.1f ms' % (np.percentile(np.abs(d - np.round(d)), 95) * hop / SR * 1000)); add = []; no = 0; h = w[:WL]
for a, b, e in zip(P[:-1], P[1:], d):
    m = int(round(e))
    if 2 <= m <= 3:
        for j in range(1, m):
            at = int(round(a + (b - a) * j / m)); q = r[at - 90:at + WL + 90]; c = np.correlate(q, h, 'valid') / (np.sqrt(np.convolve(q ** 2, np.ones(WL), 'valid')) * np.linalg.norm(h)); i = int(c.argmax()); g = float((q[i:i + WL] * h).sum() / (h ** 2).sum())
            if c[i] > .12 and g > .35: add.append((at - 90 + i, min(1.05, max(.8, g)), round(float(c[i]), 2)))
            else: no += 1
print(f'gaps filled {len(add)}, likeness {sorted(a[2] for a in add)}; left as gaps {no}'); P = np.concatenate([P, [a[0] for a in add]]).astype(int); G = np.concatenate([G, [a[1] for a in add]]); o = np.argsort(P); X[st_] = [w, P[o], G[o].astype(np.float32)]; f = build(); print('explained %.3f' % (1 - ((y - f) ** 2).sum() / (y ** 2).sum()), {a: len(v[1]) for a, v in X.items()})
N = dict(names=list(X), A=T['A'])
for k, v in enumerate(X.values()):
    for c, u in zip('wpg', v): N[f'{c}{k}'] = u
np.savez(f'treble_{n}.npz', **N)
