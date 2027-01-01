"""drums2.py PIECE PREFIX   every kind of stroke's own sound out of the separated drums, also where strokes lie over each other: the sounds of all kinds that together explain the recording best (least squares,
conjugate gradients, a brake that grows along the sound), then each stroke's strength, and once more. -> drums_PIECE.npz"""
import sys, numpy as np, soundfile as sf
n, pre = int(sys.argv[1]), sys.argv[2]; x, SR = sf.read(f'sep/{pre}{n}_drums.wav', dtype='float32'); m = x.mean(1).astype(np.float64); Z = np.load('strokes.npz'); K = [Z[k] for k in Z.files if k.startswith(f'{n}_')]; A = 60; LEN = int(.40 * SR)
P = [p[(p > A) & (p < len(m) - 10)] - A for p in K]; y = np.concatenate([m, np.zeros(LEN)]); t = np.arange(LEN) / SR
import scipy.signal as ss
from pieces import WHOLE
if n == 3 and n not in WHOLE:                                                              # a kind that holds two sorts of strokes (bass drum and snare are alike in the depth): apart by their middle and treble
    bd = [ss.sosfiltfilt(ss.butter(4, [u / (SR / 2), v / (SR / 2)], 'band', output='sos'), y) for u, v in ((60, 250), (900, 3500), (5000, 14000))]; Q_ = []
    for k, p in enumerate(P):
        F_ = np.log(np.stack([[np.sqrt((b[q + 30:q + 30 + int(.05 * SR)] ** 2).mean()) + 1e-5 for b in bd] for q in p])); T_ = F_[:, 1:] - F_[:, :1] * .3; c = np.stack([np.percentile(T_, 15, 0), np.percentile(T_, 85, 0)])
        for _ in range(20): a_ = np.argmin(((T_[:, None] - c[None]) ** 2).sum(2), 1); c = np.stack([T_[a_ == j].mean(0) if (a_ == j).any() else c[j] for j in (0, 1)])
        gap = np.linalg.norm(c[1] - c[0]) / (np.mean([T_[a_ == j].std(0).mean() for j in (0, 1) if (a_ == j).any()]) + 1e-9); big = min((a_ == 0).sum(), (a_ == 1).sum())
        if gap > 4.2 and big >= 8: Q_ += [p[a_ == 0], p[a_ == 1]]; print(f'  kind {k}: two sorts, {(a_ == 0).sum()} and {(a_ == 1).sum()} strokes ({gap:.1f} apart)')
        else: Q_.append(p)
    P = Q_
G = [np.ones(len(p)) for p in P]
def fwd(W): f = np.zeros(len(y)); [f.__setitem__(slice(p, p + LEN), f[p:p + LEN] + g * w) for w, q, h in zip(W, P, G) for p, g in zip(q, h)]; return f
def bwd(r): return np.stack([sum(g * r[p:p + LEN] for p, g in zip(q, h)) for q, h in zip(P, G)])
for turn in range(3):
    brake = np.array([(h**2).sum() for h in G])[:, None] * (.03 + .6 * np.clip((t - .12) / .28, 0, 1)**2)[None] + .3; W = np.zeros((len(P), LEN)); b = bwd(y); r = b.copy(); d = r / (brake + 1); rz = (r * d).sum(); pre_ = 1 / (brake + np.array([(h**2).sum() for h in G])[:, None]); d = r * pre_; rz = (r * d).sum()
    for it in range(12):
        q = bwd(fwd(d)) + brake * d; al = rz / (d * q).sum(); W += al * d; r -= al * q; z = r * pre_; rn = (r * z).sum(); d = z + rn / rz * d; rz = rn
        if rn < 1e-6 * (b * b * pre_).sum(): break
    f = fwd(W)
    for k in range(len(P)):                                         # strengths: what of this sound is there, with the others as they are
        w = W[k][:4400]; e = (w**2).sum() + 1e-9; g = np.array([((y[p:p + 4400] - f[p:p + 4400] + h * w) * w).sum() / e for p, h in zip(P[k], G[k])]); g = np.clip(g, 0, 2.5); G[k] = g / max(.2, np.median(g))
import scipy.signal as ss
b_, a_ = ss.butter(2, 210 / (SR / 2)); LO = ss.filtfilt(b_, a_, np.pad(W, ((0, 0), (0, 2000))), axis=1)[:, :LEN]; HI = W - LO; e_ = lambda q, u, v: (q[int(u * SR):int(v * SR)] ** 2).sum() / (v - u) + 1e-12
for k in range(len(P)):                                                 # a bass drum has a tone of its own and falls soon; what has no thump at its start gets no low part at all
    thump = e_(LO[k], 0, .05) / e_(LO[k], .1, .3); part = e_(LO[k], 0, .05) / (e_(LO[k], 0, .05) + e_(HI[k], 0, .05)); keep_ = thump > 3 and part > .15; LO[k] *= np.exp(-np.maximum(0, t - .13) / .05) * keep_; print(f'  kind {k}: low part {part:.2f} of the start, start against ring {thump:.1f}: ' + ('a thump, kept short' if keep_ else 'left out'))
# the treble of a sound must not hold the next hi-hat
sos = ss.butter(4, 2500 / (SR / 2), output='sos'); TL = ss.sosfiltfilt(sos, np.pad(HI, ((0, 0), (0, 2000))), axis=1)[:, :LEN]; TR = HI - TL; hb = ss.butter(4, 5000 / (SR / 2), 'high', output='sos'); en_ = lambda q: ss.sosfiltfilt(ss.butter(2, 45 / (SR / 2), output='sos'), np.abs(ss.sosfiltfilt(hb, q))); Eh = np.maximum(en_(y), 0)
for k in range(len(P)):
    own = np.maximum(en_(TR[k]), 1e-9); i_ = int(.03 * SR); run = own.copy(); run[i_:] = np.minimum.accumulate(own[i_:]); c_ = np.minimum(1, run / own); up = int(np.argmax(c_ < .75)) if (c_ < .75).any() else LEN; late = np.arange(LEN) - up; c_ = c_ * np.where(late > 0, np.exp(-np.maximum(late, 0) / (.02 * SR)), 1); TR[k] *= c_; print(f'  kind {k}: treble rises again after {up / SR * 1000:.0f} ms: cut there')          # a sound of a drum only falls after its start: what rises again is the next stroke
# hi-hats that no stroke has: one more kind, treble only
from scipy.signal import find_peaks
W = LO + TL + TR; f = fwd(W); left_ = y - f; El = en_(left_); pk, _ = find_peaks(Eh, height=.30 * np.percentile(Eh, 99.5), distance=int(.05 * SR)); al = np.sort(np.concatenate(P)) + A; miss = np.array([q for q in pk if np.abs(al - q).min() > .03 * SR and q + LEN < len(m) and q > 3000])
guess = 0
if len(miss) > 12:
    guess = 1
    XH = ss.sosfiltfilt(ss.butter(4, 3000 / (SR / 2), 'high', output='sos'), y); at_ = np.array([q - 500 + int(np.argmax(np.gradient(Eh[q - 500:q + 100]))) for q in miss]); H = np.stack([XH[q - A:q - A + int(.12 * SR)] for q in at_])
    for it in range(4):                                                 # laid over each other to the sample
        ref_ = H.mean(0); lag = [int(np.argmax(np.correlate(XH[q - A - 120:q - A + 120 + int(.05 * SR)], ref_[:int(.05 * SR)], 'valid'))) - 120 if it else 0 for q in at_]; at_ = at_ + np.array(lag); H = np.stack([XH[q - A:q - A + int(.12 * SR)] for q in at_])
    r_ = H @ H.mean(0) / (np.linalg.norm(H, axis=1) * np.linalg.norm(H.mean(0)) + 1e-9); one = H[np.argsort(-r_)[len(r_) // 10]]; w = np.zeros(LEN); w[:H.shape[1]] = (H[r_ > np.median(r_)].mean(0) if np.median(r_) > .6 else one) * np.exp(-np.maximum(0, np.arange(H.shape[1]) / SR - .03) / .02); g = np.array([np.sqrt((h ** 2).mean()) for h in H]) / np.sqrt((w[:H.shape[1]] ** 2).mean()); print(f'  hi-hat: {len(miss)} strokes that had none, alike {np.median(r_):.2f}, strengths {np.percentile(g, [10, 50, 90]).round(2).tolist()}'); W = np.concatenate([W, w[None]]); P.append(at_ - A); G.append(np.clip(g, 0, 2))
f = fwd(W); left = m - f[:len(m)]; print(f'piece {n}: {1 - (left**2).sum() / (m**2).sum():.2f} of the drums explained'); hz = np.fft.rfftfreq(LEN, 1 / SR)
for k in range(len(P)):
    S = np.abs(np.fft.rfft(W[k]))**2; c = np.cumsum(S) / (S.sum() + 1e-12); en = np.cumsum(W[k]**2) / ((W[k]**2).sum() + 1e-12); print(f'  kind {k}: {len(P[k])} strokes, peak {np.abs(W[k]).max():.2f}, sound: middle {hz[np.searchsorted(c, .5)]:.0f} Hz, 95 % below {hz[np.searchsorted(c, .95)]:.0f} Hz, over after {np.searchsorted(en, .95) / SR * 1000:.0f} ms, strengths {np.percentile(G[k], [10, 50, 90]).round(2).tolist()}')
np.savez(f'drums_{n}.npz', n=len(P), guess=guess, **{f'w{k}': W[k].astype(np.float32) for k in range(len(P))}, **{f'p{k}': P[k] for k in range(len(P))}, **{f'g{k}': G[k] for k in range(len(P))}); sf.write(f'sep/{pre}{n}_drums_again.wav', f[:len(m)].astype(np.float32), SR)
