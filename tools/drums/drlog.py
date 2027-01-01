"""drlog.py dr.txt [PIECES]   from the log of port/drlog.lua: per track, in how many pictures it was asked for, played, and played with its drums; every stretch of more than 6 pictures where it plays without them"""
import sys, numpy as np
has = {int(x) for x in sys.argv[2].split(',')} if len(sys.argv) > 2 else {3, 4, 5, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 19, 20}
R = [l.replace('|', ' ').split() for l in open(sys.argv[1])][1:]; R = np.array([[int(x) if i not in (11, 12) else int(x, 16) for i, x in enumerate(r)] for r in R if len(r) == 24]); f, trk, left, son, dst, act = R[:, 0], R[:, 1], R[:, 2], R[:, 7], R[:, 9], R[:, 6]; lev = R[:, 19]
for t in np.unique(trk[act > 0]):
    m = (trk == t) & (act > 0); p = m & (son == 2) & (lev > 0); print(f'  track {t}: {m.sum()} pictures, sounding {p.sum()}' + (f', with drums {(p & (dst == 1)).sum()}' if t in has else ', has none'), end='')
    if t in has:
        w = p & (dst != 1); e = np.flatnonzero(np.diff(np.concatenate([[0], w.astype(int), [0]]))); print('; without them:', [(int(f[a]), int(b - a), int(dst[a])) for a, b in zip(e[::2], e[1::2]) if b - a > 6], end='')
    print()
print(f'  store at least {R[(son == 2) & (act == 2)][:, 8].min() if ((son == 2) & (act == 2)).any() else "-"} blocks; chunks sent again {R[-1, 20]}; sets of area sounds: {[(int(f[i]), int(R[i, 4])) for i in [0, *(np.flatnonzero(np.diff(R[:, 4])) + 1)]][:12]}')
