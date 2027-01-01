"""soft.py PIECE [NEW]   after instem.py: hi-hats that treble.py could not prove, because they never return exactly (more kinds of them than it looks for, or noise). Every stroke of the separated drums' treble (above 5 kHz) where no known one lies gets
the sound that is nearest to it in colour and length, as loud as it is there, at its place: a known hi-hat, or one of NEW (default 0) sounds cut out of the separated drums themselves. Without them a steady hi-hat comes and goes. -> treble_N.npz"""
import sys, numpy as np, soundfile as sf, scipy.signal as ss; from pieces import grid
n = int(sys.argv[1]); NEW = int(sys.argv[2]) if len(sys.argv) > 2 else 0; SR = 44100; L, st, ph = grid(n); hop = L / st; hp = ss.butter(6, 5000 / (SR / 2), 'high', output='sos'); hi = lambda q: ss.sosfiltfilt(hp, q)
x = sf.read(f'sep/t{n}_drums.wav', dtype='float32')[0].mean(1); d = np.concatenate([hi(x), np.zeros(SR)]); T = dict(np.load(f'treble_{n}.npz')); names = [str(a) for a in T['names']]; A = int(T['A']); S = [[T[f'w{k}'].astype(float), T[f'p{k}'].astype(int), T[f'g{k}'].astype(float)] for k in range(len(names))]
env = lambda q, ms=3: np.sqrt(np.maximum(0, ss.fftconvolve(q ** 2, np.ones(int(ms * SR / 1000)) / int(ms * SR / 1000), 'same')))
first = lambda w: max(0, int(np.argmax(np.diff(env(hi(np.pad(w, (400, 400)))))[:2400])) - 400)
def play(ks):                                                           # what these sounds play there
    f = np.zeros(len(d))
    for k in ks:
        w, P, G = S[k]; h = hi(np.pad(w, (400, 400)))
        for a, g in zip(P, G):
            if 400 < a < len(f) - len(h): f[a - 400:a - 400 + len(h)] += g * h
    return f
for k in (0, 1):                                                        # a snare or bass drum whose treble swells up only later: that is something else of the recording, no drum
    late = int(env(S[k][0])[:9000].argmax()) - A
    if late > .06 * SR: S[k][0] = S[k][0] * 0; print(f'{n}: the treble of the {names[k]} is loudest {late / 44.1:.0f} ms late: not its own, out')
E0 = env(d); top0 = np.percentile(E0[ss.find_peaks(E0, distance=int(.06 * SR))[0]], 97); up = lambda e, a: e[a:a + 880].max() - e[max(0, a - 1320):max(1, a - 220)].mean()
for k in range(len(S) - 1, 1, -1):                                      # a stroke of a hi-hat where the separated drums have none: out
    at = first(S[k][0]); ok = np.array([up(E0, max(0, p + at - 60)) > max(.08 * top0, .3 * g * env(hi(S[k][0]))[at:at + 880].max()) for p, g in zip(S[k][1], S[k][2])], bool); print(f'   {names[k]}: {int((~ok).sum())} of {len(ok)} strokes are none'); S[k][1], S[k][2] = S[k][1][ok], S[k][2][ok]
    if len(S[k][1]) < 10: S.pop(k); names.pop(k)
f = play([k for k in range(len(S)) if k != 1])          # (not the bass drum: it is played at a low rate, without this treble)
E, F = env(d), env(f); top = np.percentile(E[ss.find_peaks(E, distance=int(.06 * SR))[0]], 97); w5 = int(.005 * SR)
rise = lambda e, a: e[a:a + 4 * w5].max() - e[max(0, a - 6 * w5):max(1, a - w5)].mean()
def onset(pk): s = max(0, pk - int(.025 * SR)); return s + int(np.argmax(np.diff(E[s:pk + 1]))) if pk > s + 2 else pk
on = np.array(sorted({onset(p) for p in ss.find_peaks(E, height=.1 * top, distance=int(.045 * SR))[0]})); on = on[(on > 2000) & (on < len(x) - 8000)]
k_ = ((on / SR - ph) / hop); off = np.abs(k_ - np.round(k_)) * hop; on = on[(off < .030) & np.array([rise(E, a) > .12 * top and rise(F, a - w5 // 2) < .4 * rise(E, a) for a in on])]          # on the beat, a stroke indeed, and not played yet
def look(q): h = np.abs(np.fft.rfft(q[:4410] * np.hanning(8820)[4410:], 8820)); z = [np.log((h[int(a / 5):int(b / 5)] ** 2).sum() + 1e-9) for a, b in ((5000, 6500), (6500, 8000), (8000, 10000), (10000, 12500), (12500, 16000))]; e = [np.log((q[int(u * 44.1):int(v * 44.1)] ** 2).mean() + 1e-12) for u, v in ((0, 15), (15, 35), (35, 60), (60, 100))]; return np.array([*(z - np.mean(z)), *(.7 * (e - np.mean(e)))])
V = np.stack([d[a - 30:a - 30 + 5000] for a in on]); Y = np.stack([look(v) for v in V]); hats = [k for k in range(2, len(S)) if len(S[k][1]) >= 10]; at0 = {k: first(S[k][0]) for k in hats}; snd = [(k, look(hi(np.pad(S[k][0], (400, 6000)))[400 + at0[k] - 30:][:5000])) for k in hats]
print(f'{n}: {len(on)} strokes of the separated drums that nobody plays; hi-hats so far: {[(names[k], len(S[k][1])) for k in hats]}')
if NEW:                                                                 # new ones: groups of these strokes; the sound of each is the stroke nearest to its middle, as it is (a mean of noise would be dull)
    rng = np.random.default_rng(3); c = Y[rng.choice(len(Y), NEW, replace=False)]
    for _ in range(40): who = ((Y[:, None] - c[None]) ** 2).sum(2).argmin(1); c = np.stack([Y[who == j].mean(0) if (who == j).any() else Y[rng.integers(len(Y))] for j in range(NEW)])
    loud = np.array([env(v)[:900].max() for v in V])
    for j in range(NEW):
        m = np.flatnonzero((who == j) & (loud > np.percentile(loud, 35))); m = m if len(m) else np.flatnonzero(who == j); i = m[((Y[m] - c[j]) ** 2).sum(1).argmin()]; w = np.zeros(A + 30 + 5000); w[A - 30:A - 30 + 5000] = V[i]; w[:A - 30] = 0; w *= np.r_[np.ones(len(w) - 2400), np.linspace(1, 0, 2400) ** 1.5]; S.append([w, np.zeros(0, int), np.zeros(0)]); names.append(f'hat {max([int(a[4:]) for a in names if a.startswith("hat ")] or [0]) + 1}'); k = len(S) - 1; at0[k] = A; snd.append((k, look(V[i])))
Q = np.stack([q for _, q in snd]); who = ((Y[:, None] - Q[None]) ** 2).sum(2).argmin(1); rms = lambda q: np.sqrt((q[:2600] ** 2).mean()); R = [rms(hi(np.pad(S[k][0], (400, 6000)))[400 + at0[k] - 30:]) for k, _ in snd]
for j, (k, _) in enumerate(snd):
    m = np.flatnonzero(who == j); g = np.array([min(1.8, rms(V[i]) / R[j]) for i in m]); S[k][1] = np.concatenate([S[k][1], on[m] - at0[k]]); S[k][2] = np.concatenate([S[k][2], g]); o = np.argsort(S[k][1]); S[k][1], S[k][2] = S[k][1][o].astype(int), S[k][2][o].astype(np.float32)
    if len(m): print(f'   {names[k]}: {len(m)} more, strengths {np.percentile(g, [10, 50, 90]).round(2).tolist()}, apart in colour {np.sqrt(((Y[m] - Q[j]) ** 2).mean()):.2f}')
for _ in range(3):                                                      # every hi-hat as loud as the separated drums are there
    F = env(play([k for k in range(len(S)) if k != 1]))
    for k in range(2, len(S)):
        at = at0[k] if k in at0 else first(S[k][0]); r = np.array([np.sqrt((E0[p + at:p + at + 1760] ** 2).mean() / max(1e-12, (F[p + at:p + at + 1760] ** 2).mean())) for p in S[k][1]]); S[k][2] = np.clip(S[k][2] * np.clip(r, .6, 1.5), .1, 2).astype(np.float32)
N = dict(names=names, A=A)
for k, (w, P, G) in enumerate(S): N[f'w{k}'], N[f'p{k}'], N[f'g{k}'] = w.astype(np.float32), P, G
np.savez(f'treble_{n}.npz', **N)
