"""instem.py PIECE [write]   is a sound a drum, or a note of the melody that happens to return? How much of each treble sound (treble_N.npz) the separated drums hold at its strokes (1 = all, 0 = the separation says it is no drum), and how
steady its places in the bar are (1 = always the same ones, 0 = anywhere). write: only the drums stay"""
import sys, numpy as np, soundfile as sf, scipy.signal as ss; from pieces import grid
n = int(sys.argv[1]); L, st, ph = grid(n); hop = L / st; x, SR = sf.read(f'sep/t{n}_drums.wav', dtype='float32'); hp = ss.butter(6, 3500 / (SR / 2), 'high', output='sos'); d = np.concatenate([ss.sosfiltfilt(hp, x.mean(1)), np.zeros(SR)]); y = np.concatenate([ss.sosfiltfilt(hp, sf.read(f'in/t{n}.wav', dtype='float32')[0].mean(1)), np.zeros(SR)])
T = dict(np.load(f'treble_{n}.npz')); names = [str(a) for a in T['names']]; WL = 3000; A = int(T['A']); keep = []
for k, a in enumerate(names):
    w = T[f'w{k}'][:WL]; P, G = T[f'p{k}'], T[f'g{k}']; e = (w ** 2).sum(); v = np.array([(d[p:p + WL] * w).sum() / e / max(g, .05) for p, g in zip(P, G)]); r = np.array([(y[p:p + WL] * w).sum() / e / max(g, .05) for p, g in zip(P, G)]); s = ((P + A) / SR - 2 - ph) / hop; off = np.abs(s - np.round(s)) * hop * 1000; bar = 16 if st % 16 == 0 else 12; h = np.bincount(np.round(s).astype(int) % bar, minlength=bar) / len(P); ent = 1 + (h[h > 0] * np.log(h[h > 0])).sum() / np.log(bar)
    hold = float(np.abs(np.exp(2j * np.pi * s).mean())); loose = hold < .5 and ent < .5 and np.median(v) < (.5 if k == 1 else .2); ok = not loose and (np.median(v) > .12 or ent > .5); print(f'{n} {a}: {len(P)} strokes, in the separated drums {np.percentile(v, [10, 50, 90]).round(2).tolist()} (in the recording {np.median(r):.2f}), steady places {ent:.2f}, on the beat {hold:.2f}, level {np.sqrt((w ** 2).mean()):.4f}{"" if ok else "   -> NO DRUM"}'); keep += [k] * int(ok or k < 2); gone = globals().get('gone', []) + ([a] if k < 2 and not ok else [])
if len(sys.argv) > 2:
    N = dict(names=[names[k] for k in keep], A=T['A'])
    for j, k in enumerate(keep):
        for c in 'wpg': N[f'{c}{j}'] = T[f'{c}{k}']
        if names[k] in gone: N[f'p{j}'] = N[f'p{j}'][:0]; N[f'g{j}'] = N[f'g{j}'][:0]
    np.savez(f'treble_{n}.npz', **N)
D = dict(np.load(f'drums_{n}.npz')); q = 60                     # the low and middle sounds come out of the separated drums, but the bass leaks into them: such strokes lie anywhere between the steps
for k in range(int(D['n'])):
    P = D[f'p{k}']; s = ((P + q) / SR - 2 - ph) / hop
    if len(P) == 0: continue
    off = np.median(np.abs(s - np.round(s))) * hop * 1000; h = np.bincount(np.round(s).astype(int) % bar, minlength=bar) / len(P); ent = 1 + (h[h > 0] * np.log(h[h > 0])).sum() / np.log(bar); hold = float(np.abs(np.exp(2j * np.pi * s).mean())); loose = hold < .5 and ent < .5; print(f'  low {k}: {len(P)} strokes, peak {np.abs(D[f"w{k}"]).max():.2f}, on the beat {hold:.2f}, steady places {ent:.2f}{"   -> the bass, no drum" if loose else ""}')
    if loose: D[f'p{k}'] = P[:0]; D[f'g{k}'] = D[f'g{k}'][:0]
if len(sys.argv) > 2: np.savez(f'drums_{n}.npz', **D)
