"""intro.py PIECE A   the strokes before the loop's excerpt, from the recording itself: the known sounds (treble_N.npz above 3.5 kHz) looked for in in/tNi.wav (it begins at 0; the excerpt tN at A - 2). Check: the 6 s that both
have must give the strokes that are known there. -> intro_N.npz (sound, sample in the track, strength)"""
import sys, numpy as np, soundfile as sf, scipy.signal as ss, scipy.fft as F
n, a = int(sys.argv[1]), float(sys.argv[2]); SR = 44100; T = np.load(f'treble_{n}.npz'); names = [str(x) for x in T['names']]; A = int(T['A']); hp = ss.butter(6, 3500 / (SR / 2), 'high', output='sos')
x = sf.read(f'in/t{n}i.wav', dtype='float32')[0].mean(1); y = np.concatenate([ss.sosfiltfilt(hp, x), np.zeros(SR)]); off = int((a - 2) * SR); W = [T[f'w{k}'][:3000] for k in range(len(names))]; WL = 3000; full = [T[f'w{k}'] for k in range(len(names))]
def find(y, stop, bars):
    r = y.copy(); out = []; M = 1 << 20
    for turn in range(400):
        best = (0,); cs = np.cumsum(np.concatenate([[0], r.astype(np.float64) ** 2])); loc = np.sqrt(np.maximum(cs[WL:] - cs[:-WL], 1e-6))
        R = F.rfft(r, M)
        c_ = []
        for k, w in enumerate(W):
            nw = np.linalg.norm(w); c = F.irfft(R * np.conj(F.rfft(w, M)), M)[:len(loc)]; q = c / (nw * loc); g = c / nw ** 2; q[(g < .45) | (g > (6 if k > 1 else 1.7))] = 0; q[stop:] = 0; pk, _ = ss.find_peaks(np.where(q > bars[k], q, 0), distance=1800); c_ += [(q[p] * np.sqrt(g[p] * nw), p, k, g[p], q[p]) for p in pk]
        if not c_: break
        c_.sort(reverse=True); used = []
        for s, p, k, g, q in c_:                                       # the clearest ones that do not touch each other, then look again
            if all(abs(p - u) > 9000 for u in used): r[p:p + len(full[k])] -= g * full[k]; out.append((k, p, g, q)); used.append(p)
            if len(used) > 12: break
    return sorted(out, key=lambda t: t[1])
known = [(k, int(p) + off, float(g)) for k in range(len(names)) for p, g in zip(T[f'p{k}'], T[f'g{k}']) if int(p) + off < (a + 3.7) * SR and g > .2]
for bar in (.30, .36, .42):
    bars = [bar + (.1 if k > 1 else 0) for k in range(len(names))]; S = find(y, len(x) - 4000, bars); both = [t for t in S if t[1] > off + 500 and t[1] < (a + 3.7) * SR]; hit = sum(any(k == u[0] and abs(p - u[1]) < 300 for u in both) for k, p, g in known); print(f'bar {bar}: {len(S)} strokes, {sum(t[1] <= off + 500 for t in S)} before the excerpt; in the part both have: {len(known)} known, {hit} of them found, {len(both) - hit} others')
    print('   by sound:', {names[k]: (sum(t[0] == k for t in known), sum(k == u[0] and any(k == t[0] and abs(t[1] - u[1]) < 300 for t in known) for u in both), sum(u[0] == k for u in S if u[1] <= off + 500)) for k in range(len(names))})
if len(sys.argv) > 3:                                                   # the choice: SOUND:BAR,... in the order of the names
    want = {int(q.split(':')[0]): float(q.split(':')[1]) for q in sys.argv[3].split(',')}; S = [t for t in find(y, len(x) - 4000, [want.get(k, 9) for k in range(len(names))]) if t[1] <= off + 500]; from pieces import P as T_; hop, ph = T_[n][1] / T_[n][2], T_[n][0] + T_[n][3]
    for k in want: P = [(p + A) / SR for q, p, _, _ in S if q == k]; z = [(t - ph) / hop for t in P]; print(names[k], len(P), 'strokes, sixteenths from the loop:', [int(round(v)) for v in z], 'off the beat (ms):', [int(round((v - round(v)) * hop * 1000)) for v in z], 'strengths', [round(float(g), 2) for q, _, g, _ in S if q == k])
    np.savez(f'intro_{n}.npz', k=[t[0] for t in S], p=[t[1] for t in S], g=[t[2] for t in S])
