"""treble.py PIECE [HATS [real]]   the treble of the drums (above 3.5 kHz) out of the CD's recording itself: the sounds return exactly, so each is solved out of all its strokes together (what is not drum cancels out), then
looked for in what is left, more strokes found, solved again. Start: bass drum and snare (drums_N.npz), and groups of strokes whose waves are alike (hatgr.npz). -> treble_N.npz"""
import sys, time, numpy as np, soundfile as sf, scipy.signal as ss, scipy.fft as sfft; n = int(sys.argv[1]); t0 = time.time(); from pieces import grid, WHOLE; L, st, ph = grid(n); hop = L / st
mx, SR = sf.read(f'in/t{n}.wav', dtype='float32'); hp = ss.butter(6, 3500 / (SR / 2), 'high', output='sos'); LEN = int(.36 * SR); A = 200; y = np.concatenate([ss.sosfiltfilt(hp, mx.mean(1)), np.zeros(LEN)]).astype(np.float32); N = len(y); D = np.load(f'drums_{n}.npz'); F = np.load(f'hat{n}.npy'); Z = np.load(f'hatgr{n}.npz'); LG = Z['LG']; p = F[:, 0].astype(int)
K = [np.sort(D['p1'] + 60 - A), np.sort(D['p0'] + 60 - A)]; names = ['snare', 'bass drum']
pick = [Z['gr'][5], Z['gr'][6]] if n == 3 and n not in WHOLE else [g for g in Z['gr'] if (g & ((F[:, 6] > 0) | (F[:, 7] > 0))).sum() < .3 * g.sum()][:2]; print('groups:', [int(g.sum()) for g in Z['gr']], 'hats from', [int(g.sum()) for g in pick])
for g in pick:                                      # the two groups on the off-beats: the hi-hats; the others were the ring of the snare
    i = np.flatnonzero(g); j = i[np.argmax(Z['R'][np.ix_(i, i)].sum(0))]; K.append(np.sort(p[i] + LG[i, j] * (i != j) - A - 200)); names.append(f'hat {len(K) - 2}')
K = [k[(k > 0) & (k < N - LEN)] for k in K]; G = [np.ones(len(k), np.float32) for k in K]; t = np.arange(LEN) / SR; brake = .03 + .5 * np.clip((t - .16) / .2, 0, 1) ** 2
def fwd(W):
    f = np.zeros(N, np.float32)
    for w, q, h in zip(W, K, G):
        for a, g in zip(q, h): f[a:a + LEN] += g * w
    return f
def bwd(r): return np.stack([np.sum([g * r[a:a + LEN] for a, g in zip(q, h)], 0) if len(q) else np.zeros(LEN, np.float32) for q, h in zip(K, G)])
def solve(its=9):
    s = np.array([(h ** 2).sum() for h in G])[:, None]; B = s * brake[None] + .5; pre = 1 / (B + s); W = np.zeros((len(K), LEN), np.float32); r = bwd(y); z = r * pre; d = z.copy(); rz = (r * z).sum()
    for _ in range(its): q = bwd(fwd(d)) + B * d; al = rz / (d * q).sum(); W += (al * d).astype(np.float32); r = r - al * q; z = r * pre; rn = (r * z).sum(); d = z + rn / rz * d; rz = rn
    return W
def strengths(W, f):
    for k in range(len(K)):
        w = W[k][:4000]; e = (w ** 2).sum() + 1e-9; g = np.array([((y[a:a + 4000] - f[a:a + 4000] + h * w) * w).sum() / e for a, h in zip(K[k], G[k])]); G[k] = np.clip(g / max(1e-3, np.median(g)), 0, 2.2).astype(np.float32)
E0 = float((y ** 2).sum()); M = 1 << int(np.ceil(np.log2(N + 8192))); W0 = 2200; NH = int(sys.argv[2]) if len(sys.argv) > 2 else 4
W = solve(); f = fwd(W); strengths(W, f); f = fwd(W); print(f'bass drum, snare and first hats: {1 - float(((y - f) ** 2).sum()) / E0:.3f} of the treble, {time.time() - t0:.0f} s', flush=True)
envl = lambda q: ss.sosfiltfilt(ss.butter(2, 80 / (SR / 2), output='sos'), np.abs(q)); hb2 = ss.butter(4, 6000 / (SR / 2), 'high', output='sos'); base = fwd([W[0], W[1], *[w * 0 for w in W[2:]]]); rest = y - base; E = envl(ss.sosfiltfilt(hb2, rest)); g_ = np.gradient(E); pk, _ = ss.find_peaks(E, height=.10 * np.percentile(E, 99.7), distance=int(.05 * SR)); on = np.array([max(0, q - 500) + int(np.argmax(g_[max(0, q - 500):q + 1])) for q in pk]); main_ = np.concatenate(K[:2]) + A; on = on[(on > 3000) & (on < N - 2 * LEN)]; on = on[[np.abs(main_ - o).min() > .03 * SR for o in on]]
print(f'{len(on)} more treble strokes beside them', flush=True); rng = np.random.default_rng(2); V = np.stack([rest[o - 300 - A:o - A + W0 + 300] for o in on]); H = [w[:W0] for w in W[2:]]; amp_ = np.sqrt((V[:, 300:300 + W0] ** 2).mean(1)); o_ = np.argsort(-amp_); H += [V[o_[int(len(o_) * u)], 300:300 + W0].copy() for u in np.linspace(.12, .8, max(0, NH - len(H)))]
VF = sfft.rfft(V, 8192)
for it in range(10):                                                    # every stroke to the sound that fits it best (at its best place), every sound the mean of its strokes
    C = np.stack([sfft.irfft(VF * np.conj(sfft.rfft(h, 8192)), 8192)[:, :601] / (np.linalg.norm(h) + 1e-9) for h in H]); b = C.max(2); lag = C.argmax(2); who = b.argmax(0); gain = b.max(0)
    for k in range(len(H)):
        m_ = np.flatnonzero(who == k)
        if len(m_) < 5: H[k] = V[rng.integers(len(V)), 300:300 + W0].copy(); continue
        H[k] = sum(V[i, lag[k, i]:lag[k, i] + W0] * gain[i] for i in m_) / (sum(gain[i] ** 2 for i in m_) + 1e-9)
fit_ = gain / (np.linalg.norm(np.stack([V[i, lag[who[i], i]:lag[who[i], i] + W0] for i in range(len(V))]), axis=1) + 1e-9); K = K[:2]; G = G[:2]; names = names[:2]
for k in range(len(H)):
    m_ = np.flatnonzero((who == k) & (fit_ > .18))
    if len(m_) >= 5: K.append(on[m_] - A - 300 + lag[k, m_]); G.append((gain[m_] / np.median(gain[m_])).astype(np.float32)); names.append(f'hat {len(K) - 2}'); print(f'   hat {len(K) - 2}: {len(m_)} strokes, like their mean {np.percentile(fit_[m_], [10, 50, 90]).round(2).tolist()}')
for turn in range(3): W = solve(); f = fwd(W); strengths(W, f); f = fwd(W); print(f'round {turn}: {1 - float(((y - f) ** 2).sum()) / E0:.3f} of all treble explained', flush=True)
if len(sys.argv) > 3:                                                    # "real": only strokes the recording has. Each is held against what is left there without it; the bar is what the sound reaches at places picked at random
    rng = np.random.default_rng(5); WL = 3000
    def like(W, k, r, at, lag=60):                                      # best likeness within +-lag, and where
        w = W[k][:WL]; q = r[at - lag:at + WL + lag]; c = np.correlate(q, w, 'valid'); e = np.sqrt(np.convolve(q ** 2, np.ones(WL), 'valid')) * np.linalg.norm(w) + 1e-9; c = c / e; j = int(c.argmax()); return float(c[j]), at - lag + j
    for turn in range(8):
        W = solve(); f = fwd(W); strengths(W, f); f = fwd(W); r = y - f; bars = [0, 0]
        for k in range(2, len(K)): B_ = [w.copy() for w in W]; B_[k][:WL] = W[k][:WL][::-1]; bars.append(max(.24, float(np.percentile([like(B_, k, r, int(a), 300)[0] for a in rng.integers(4000, N - 2 * LEN, 300)], 99))))      # chance: the sound backwards
        for k in range(2, len(K)):
            keep = [];
            for a, g in zip(K[k], G[k]):
                q = r[a - 60:a + WL + 60].copy(); q[60:60 + WL] += g * W[k][:WL]; w = W[k][:WL]; v = float((q[60:60 + WL] * w).sum() / (np.linalg.norm(q[60:60 + WL]) * np.linalg.norm(w) + 1e-9)); keep.append(v > bars[k])
            keep = np.array(keep, bool); K[k], G[k] = K[k][keep], G[k][keep]
        gone = [names[k] for k in range(2, len(K)) if len(K[k]) < 10]
        for k in range(len(K) - 1, 1, -1):
            if len(K[k]) < 10: [X.pop(k) for X in (K, G, names, bars)]
        W = solve(); f = fwd(W); strengths(W, f); f = fwd(W); r = y - f; new = 0; print(f'real {turn}: {dict(zip(names, map(len, K)))}, bars {np.round(bars[2:], 2).tolist()}, given up {gone}', flush=True)
        if turn == 7: break
        cand = []; cs = np.cumsum(np.concatenate([[0], r.astype(np.float64) ** 2])); loc = np.sqrt(np.maximum(cs[WL:] - cs[:-WL], 1e-9)); R = sfft.rfft(r, M)
        for k in range(2, len(K)):
            w = W[k][:WL]; nw = np.linalg.norm(w) + 1e-9; c = sfft.irfft(R * np.conj(sfft.rfft(w, M)), M)[:len(loc)]; q = c / (nw * loc); pk, _ = ss.find_peaks(np.where(q > bars[k] + .04, q, 0), distance=1800); cand += [(q[a], a, k, c[a] / nw ** 2) for a in pk if c[a] / nw ** 2 > .35]
        cand.sort(reverse=True); taken = np.concatenate(K[2:]).tolist() if len(K) > 2 else []
        for q, a, k, g in cand:
            if 0 < a < N - LEN and min((abs(a - b) for b in taken), default=9e9) > 1500: K[k] = np.append(K[k], a); G[k] = np.append(G[k], np.float32(min(g, 2))); taken.append(a); new += 1
        for k in range(2, len(K)): o = np.argsort(K[k]); K[k], G[k] = K[k][o], G[k][o]
        print(f'   {new} found that were missed', flush=True)
    G[2:] = [np.minimum(g, 1.8) for g in G[2:]]; f = fwd(W); print(f'explained now {1 - float(((y - f) ** 2).sum()) / E0:.3f}')
fz = np.fft.rfftfreq(LEN, 1 / SR)
for a, w, q, g in zip(names, W, K, G): S = np.abs(np.fft.rfft(w)) ** 2; en = np.cumsum(w ** 2) / ((w ** 2).sum() + 1e-12); b = np.round((q + A - (2 + ph) * SR) / SR / hop).astype(int) % 16; print(f'  {a}: {len(q)} strokes, peak {np.abs(w).max():.3f}, middle {(S * fz).sum() / S.sum():.0f} Hz, over after {np.searchsorted(en, .95) / SR * 1000:.0f} ms, strengths {np.percentile(g, [10, 50, 90]).round(2).tolist()} | by sixteenth {np.bincount(b, minlength=16).tolist()}')
np.savez(f'treble_{n}.npz', names=names, A=A, **{f'w{k}': w for k, w in enumerate(W)}, **{f'p{k}': q for k, q in enumerate(K)}, **{f'g{k}': g for k, g in enumerate(G)}); sf.write(f'tmp{n}/treble.wav', f, SR)
