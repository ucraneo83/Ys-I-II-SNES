"""kinds.py PIECE [PREFIX]   the strokes of the bass drum, the snare and the other low or middle drums, sorted by sound, out of the separated drums (sep/PREFIXn_drums.wav): only where there is a stroke, not on every step (note_drums.py
listened to the whole recording and took notes of the melody for drums where the piece has few drums). -> strokes.npz: n_0 the bass drum, n_1 the snare, n_2... the others (samples in the excerpt, the stroke's start)"""
import os, sys, numpy as np, soundfile as sf, scipy.signal as ss, scipy.fft as F
from pieces import grid; n = int(sys.argv[1]); pre = sys.argv[2] if len(sys.argv) > 2 else 't'; L, st, ph = grid(n); hop = L / st
x, SR = sf.read(f'sep/{pre}{n}_drums.wav', dtype='float32'); m = x.mean(1); bp = lambda q, a, b: ss.sosfiltfilt(ss.butter(4, [a / (SR / 2), b / (SR / 2)], 'band', output='sos'), q).astype(np.float32); B = {k: bp(m, *v) for k, v in dict(low=(45, 160), mid=(180, 900), body=(900, 3500), top=(5000, 15000)).items()}
env = lambda q: ss.sosfiltfilt(ss.butter(2, 60 / (SR / 2), output='sos'), np.abs(q)); on = 0
for k, w in (('low', 1.), ('mid', 1.), ('body', 1.)): e = env(B[k]); g = np.maximum(np.gradient(e), 0); on = on + w * g / (np.percentile(g, 99.7) + 1e-12)
pk, _ = ss.find_peaks(on, height=.18, distance=int(.06 * SR)); pk = pk[(pk > 3000) & (pk < len(m) - int(.4 * SR))]
pos = np.array([max(0, p - 700) + int(np.argmax(np.abs(m[max(0, p - 700):p + 400]) > .15 * np.abs(m[p - 200:p + 1500]).max())) for p in pk]); s = (pos / SR - 2 - ph) / hop; off = (s - np.round(s)) * hop * 1000
print(f'piece {n}: {len(pos)} strokes with a body, off the grid (ms) 10/50/90 {np.percentile(off, [10, 50, 90]).round(1).tolist()}')
A, Z, G, half = int(.004 * SR), int(.11 * SR), 1 << 13, 260; W = np.stack([m[q - A - half:q - A - half + G] if q - A - half >= 0 and q - A - half + G <= len(m) else np.zeros(G, np.float32) for q in pos]); win = np.zeros(G, np.float32); win[half:half + A + Z] = 1; win[half + A:half + A + Z] = np.exp(-np.arange(Z) / SR / .05); f = np.fft.rfftfreq(G, 1 / SR)
PW = float(os.getenv("PW", "0")); Q = F.rfft(W * win, G); sel = (f > 50) & (f < 5000); Q = (Q * sel * (np.maximum(f, 50) / 300) ** PW).astype(np.complex64); Q /= np.linalg.norm(Q, axis=1, keepdims=True) + 1e-9; M = len(pos); R = np.zeros((M, M), np.float32); LG = np.zeros((M, M), np.int16)
def lay(ref): c = F.irfft(Q * np.conj(ref), G) * G / 2; c = np.concatenate([c[:, -half:], c[:, :half + 1]], 1); return c.max(1), c.argmax(1) - half
for j in range(M): R[j], LG[j] = lay(Q[j])
np.fill_diagonal(R, 0); free = np.ones(M, bool); kinds = []; lim = float(os.getenv('LIM', '.62'))
while len(kinds) < 12:
    cnt = ((R > lim) & free).sum(1) * free; j = int(cnt.argmax())
    if cnt[j] < 4: break
    ref = Q[j]
    for it in range(5):
        r, lag = lay(ref); g = free & (r > lim - .07)
        if g.sum() < 4: break
        ref = (Q[g] * np.exp(2j * np.pi * np.arange(Q.shape[1])[None] * lag[g][:, None] / G)).mean(0); ref /= np.linalg.norm(ref) + 1e-9
    if g.sum() < 4: free[j] = False; continue
    kinds.append((pos[g] + lag[g], r[g])); free &= ~g
bd3 = [ss.sosfiltfilt(ss.butter(4, [u / (SR / 2), v / (SR / 2)], 'band', output='sos'), m) for u, v in ((60, 250), (900, 3500), (5000, 14000))]; two = []          # bass drum and snare can be alike in the depth: apart by their middle and treble (as in drums2.py)
for P, r in kinds:
    if len(P) < 30: two.append((P, r)); continue
    V = np.log(np.stack([[np.sqrt((b[q + 30:q + 30 + int(.05 * SR)] ** 2).mean()) + 1e-5 for b in bd3] for q in P])); T_ = V[:, 1:] - V[:, :1] * .3; c = np.stack([np.percentile(T_, 15, 0), np.percentile(T_, 85, 0)])
    for _ in range(20): w_ = np.argmin(((T_[:, None] - c[None]) ** 2).sum(2), 1); c = np.stack([T_[w_ == j].mean(0) if (w_ == j).any() else c[j] for j in (0, 1)])
    gap = np.linalg.norm(c[1] - c[0]) / (np.mean([T_[w_ == j].std(0).mean() for j in (0, 1) if (w_ == j).any()]) + 1e-9); small = min((w_ == 0).sum(), (w_ == 1).sum()); print(f'  {len(P)} strokes, two sorts? {(w_ == 0).sum()} and {(w_ == 1).sum()}, {gap:.1f} apart')
    if gap > float(os.getenv('GAP', '3.7')) and small >= 8: two += [(P[w_ == 0], r[w_ == 0]), (P[w_ == 1], r[w_ == 1])]
    else: two.append((P, r))
kinds = two
en = lambda k, P: float(np.median([np.sqrt((B[k][q:q + int(.08 * SR)] ** 2).mean()) for q in P])); I = []
for P, r in kinds: e = {k: en(k, P) for k in B}; t = sum(e.values()); I.append({k: v / t for k, v in e.items()} | dict(n=len(P), r=float(r.mean()), lvl=t, hist=np.bincount(np.round((P / SR - 2 - ph) / hop).astype(int) % 16, minlength=16).tolist()))
for k, i in enumerate(I): print(f"  sound {k}: {i['n']} strokes, alike {i['r']:.2f}, level {i['lvl']:.3f}; low {i['low']:.2f} mid {i['mid']:.2f} body {i['body']:.2f} top {i['top']:.2f} | by sixteenth {i['hist']}")
print(f'  {sum(i["n"] for i in I)} of {M} strokes in {len(I)} sounds')
big = [k for k in range(len(I)) if I[k]['n'] >= min(.08 * M, .5 * sorted((i['n'] for i in I))[-2])]; bd = int(os.getenv('BD', max(big, key=lambda k: I[k]['low'] * I[k]['n'] ** .3))); sn = int(os.getenv('SN', max((k for k in big if k != bd), key=lambda k: (I[k]['body'] + I[k]['mid']) * I[k]['n'] ** .3 * I[k]['lvl'] ** .5))); order = [bd, sn] + [k for k in range(len(I)) if k not in (bd, sn)]
print(f'  bass drum = sound {bd}, snare = sound {sn}'); D = dict(np.load('strokes.npz')) if os.path.exists('strokes.npz') else {}
if os.getenv('OUT'): np.savez(os.environ['OUT'], **{f'{n}_{j}': np.sort(kinds[k][0]) for j, k in enumerate(order)})
else: np.savez('strokes.npz', **{k: v for k, v in D.items() if not k.startswith(f'{n}_')}, **{f'{n}_{j}': np.sort(kinds[k][0]) for j, k in enumerate(order)})
