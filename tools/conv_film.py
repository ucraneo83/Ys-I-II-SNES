#!/usr/bin/env python3
"""conv_film.py FILM.bin OUT FROM TO [CHECK]   a recorded cutscene (port/ys_film.c) as transfers for the SNES, planned ahead: OUT.dat (pictures' lists and data), OUT.txt (numbers).
Background: BG1, map 64x64 = the original's, 1024 places for tiles; sprites: 16x16, 128 places. A tile or sprite is loaded before it is first seen, into the place that is not needed for longest,
when the vertical blanks have room (BUDGET bytes). CHECK = every how many pictures the result, drawn from the transfers alone, is compared with the original's picture, dot by dot.
Scenes of 341 dots (the original's narrow dots) are brought to 256: of four columns three."""
import os, struct, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../port'); from film_look import Film
src, out, A, B = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]); CHECK = int(sys.argv[5]) if len(sys.argv) > 5 else 0
BUDGET = 5300; ENTRY = 300          # bytes in one vertical blank; an entry of the list takes about as long as so many bytes
TITLE = os.environ.get('YS_TITLE')          # the title (tools/title_merge.py): two still backgrounds that only fade, sprites over them; both narrowed by mixing, four dots into three. A picture of 200 x 8 dots: our own line of the menu
TWO = os.environ.get('YS_BOOK') == '2'          # Ys II: what follows with this mark would change nothing to look at in Ys I's cutscenes, but their data
NAMES = TWO and os.path.basename(src).startswith('two3')          # the names of the makers: their lines are 247 of the 320 dots wide and stand as they are, dot for dot
TOP = 9; BGN, SPN = 1024, 128           # TOP: the original's picture lines above the SNES's first
e = lambda v: v * 31 // 7
E = np.array([e(i) for i in range(8)]); bgr = lambda c: np.where(np.asarray(c) & 0x8000, np.asarray(c) & 0x7FFF, E[c & 7] << 10 | E[c >> 6 & 7] << 5 | E[c >> 3 & 7])          # (with bit 15: a mixed colour, already as the SNES wants it)
def planes(im):                    # (8, 8) colour numbers -> 32 bytes
    b = np.zeros(32, np.uint8)
    for p in range(4): b[(p >> 1) * 16 + (p & 1):(p >> 1) * 16 + 16:2] = np.packbits((im >> p & 1).astype(np.uint8), axis=1)[:, 0]
    return b.tobytes()
def sprite(g):                     # 64 words of the original -> (16, 16) colour numbers
    g = g.reshape(4, 16).astype(int); return sum(((g[k][:, None] >> (15 - np.arange(16))) & 1) << k for k in range(4))
def obj(im): return b''.join(planes(im[y:y + 8, x:x + 8]) for y, x in ((0, 0), (0, 8), (8, 0), (8, 8)))
EMPTY = bytes(32); TILE = {}; SPR = {}; LOOK = {}          # (the sprites' pictures by number)
def tid(D, b): return D.setdefault(b, len(D))
def spread(v, bars):              # the whole picture with these layers and scroll values, but for its black bars
    r = []; at = 0
    for a, z in bars: (r.append((at, a, v)) if a > at else None); r.append((a, z, (0x80, 0, 0))); at = z
    return r + ([(at, 224, v)] if at < 224 else [])
# ---- what every picture needs: cells of the map (place, tile, colour set), sprites, colours, lines
PICK = np.minimum(340, ((np.arange(256) + .5) * 341 / 256).astype(int)); COL = {}; IMG = {}
def keep(im): return IMG.setdefault(im.tobytes(), im)          # equal pictures are kept once: a long cutscene has thousands
def figures(S):                   # the little figures beside the names keep their width: what stands together is moved as one, 12 dots to the left like the text; only near the right edge closer together
    g = list(range(len(S)))
    def root(i):
        while g[i] != i: i = g[i]
        return i
    for i, a in enumerate(S):
        for j in range(i):
            if abs(a[0] - S[j][0]) <= 24 and abs(a[1] - S[j][1]) <= 32: g[root(i)] = root(j)
    r = []
    for i, v in enumerate(S): m = [S[j][0] for j in range(len(S)) if root(j) == root(i)]; x = min(m) - 8; w = max(m) + 16 - min(m); e = 320 - w; q = x - 12 if x < e - 96 else x - 64 if x > e else round(e - 108 + (x - e + 96) * 44 / 96); r.append((v[0] - min(m) + q,) + v[1:])
    return r
def centred(full, cut):           # lines that stand in the middle of the console's screen stand in the middle of ours
    lit = (full[:, 16:336] & 15 > 0); rows = np.flatnonzero(lit.any(1))
    for b in np.split(rows, np.flatnonzero(np.diff(rows) > 5) + 1) if len(rows) else []:
        x = np.flatnonzero(lit[b[0]:b[-1] + 1].any(0)); a, z = b[0] & ~7, (b[-1] | 7) + 1
        if x[0] >= 90 and abs(x[0] + x[-1] - 326) < 30: d = int(x[0] + x[-1]) // 2 - 128; cut[a:z] = full[a:z, 16 + d:272 + d]
F = Film(src); P = []; old = None; cells = {}; spcache = {}; TMP = {}; kb = ks_ = None; dirty = True
for s in F:
    dirty |= bool(s.dvram)
    if s.frame < A: continue
    if s.frame > B: break
    wide = s.width > 300; W = s.width; col = s.col.astype(int); lit = [bool(col[k * 16 + 1:k * 16 + 16].any()) for k in range(32)]; litset = lambda k, used: any(col[k * 16 + i] for i in used)
    BAR = (0, 0, 0) if len(s.lines) and s.col[256] == s.col[0] else (0x80, 0, 0)          # the border: it has the ground's colour (a flash), or is black
    parts = []; x0, vw = s.window(); win = (0, 255) if wide and NAMES else (6, 245) if wide else (x0, x0 + vw - 1)          # what is shown of the line: the player on the SNES makes the rest black
    if not wide and BAR == (0, 0, 0) and s.col[0]: win = (0, 255)          # beside the picture, too
    for i, l in enumerate(s.lines):
        a = max(0, l[0] - TOP); z = (s.lines[i + 1][0] if i + 1 < len(s.lines) else 242) - TOP; z = min(224, z)
        if z > a: parts.append((a, z, BAR if l[3] == 0xFFFF else (l[3] >> 7 & 1 | (l[3] >> 6 & 1) << 4, l[1] - (0 if wide else x0), l[2] + TOP)))
    if not parts or parts[0][0] > 0: parts.insert(0, (0, parts[0][0] if parts else 224, BAR))          # $80: black (a bar, or the console loads)
    bars = [(a, z) for a, z, v in parts if v[0] & 0x80]
    mw, mh = (32, 64, 128, 128)[s.reg[9] >> 4 & 3], (32, 64)[s.reg[9] >> 6 & 1]; need = {}; mask = (col > 0).tobytes(); k1 = (mask, tuple(parts), wide, mw, mh, win); k2 = (mask, s.sat.tobytes(), tuple(parts), wide, win)
    samebg, samesp = not dirty and k1 == kb and P, not dirty and k2 == ks_ and P; kb, ks_ = k1, k2; dirty = False          # nothing new: as in the picture before
    if not wide and not samebg:
        for a, z, (tm, hx, vy) in parts:
            if not tm & 1: continue
            for r in range((a + vy) >> 3, ((z - 1 + vy) >> 3) + 1):
                for c in range((hx + x0) >> 3, ((hx + x0 + vw - 1) >> 3) + 1):
                    r1, c1 = r % mh, c % mw; w = int(s.vram[r1 * mw + c1]); need[(r % 64) * 64 + c % 64] = w
    q = P[-1] if P else None; key = (tuple(sorted(need.items())), )
    N = P[-1]["bg"] if samebg else {}; hides = bool(col[1:].any())          # black hides what lies behind it: only in a wholly black picture nothing is needed
    for at, w in need.items():
        a = (w & 0xFFF) * 16; raw = s.vram[a:a + 16].tobytes() if a + 16 <= 0x8000 else EMPTY
        if raw == EMPTY: continue
        if raw not in cells: b = np.frombuffer(raw, np.uint8); u = 0; pl = [b[0:16:2], b[1:16:2], b[16::2], b[17::2]]; im = sum(np.unpackbits(x[:, None], axis=1).astype(int) << k for k, x in enumerate(pl)); cells[raw] = (tid(TILE, raw), tuple(np.unique(im[im > 0]).tolist()))
        t, used = cells[raw]
        if litset(w >> 12, used) or hides: N[at] = (t, w >> 12)
    S = P[-1]['sp'] if samesp else []; y0 = next((l[0] for l in s.lines if l[3] != 0xFFFF), 0); on = any(p[2][0] & 16 for p in parts)
    if on and not samesp:
        out_ = s.crowded(y0)
        for i_, (y, x, p, at) in enumerate(s.sat.reshape(-1, 4).astype(int)):
            y, x = (y & 0x3FF) - 64 + y0 - TOP, (x & 0x3FF) - 32 + (0 if wide else x0); cw, ch = 1 + (at >> 8 & 1), (1, 2, 4, 4)[at >> 12 & 3]; p = p >> 1 & 0x3FF; xl, xr = (0, vw) if wide else (x0, x0 + vw)
            if y <= -ch * 16 or y >= 224 or x <= xl - cw * 16 or x >= xr: continue
            p &= ~1 if cw == 2 else ~0; p &= ~2 if ch == 2 else ~6 if ch == 4 else ~0
            for ty in range(ch):
                for tx in range(cw):
                    X, Y = x + (cw - 1 - tx if at & 0x800 else tx) * 16, y + (ch - 1 - ty if at & 0x8000 else ty) * 16
                    if Y <= -16 or Y >= 224 or X <= xl - 16 or X >= xr: continue
                    a = (p + ty * 2 + tx) * 64
                    cut = np.array([0 <= y_ < 242 and out_[i_, y_] for y_ in range(Y + TOP, Y + TOP + 16)])          # lines in which the original leaves it out: too many sprites (the SNES would leave out the first ones instead)
                    if a + 64 > 0x8000 or cut.all(): continue
                    cut = (cut[::-1] if at & 0x8000 else cut) if cut.any() else None
                    raw = s.vram[a:a + 64].tobytes(); k = (raw, wide) if cut is None else (raw, wide, cut.tobytes())
                    if TITLE:
                        if raw not in TMP: TMP[raw] = sprite(np.frombuffer(raw, '<u2'))
                        if TMP[raw].any() and litset(16 + (at & 15), np.unique(TMP[raw][TMP[raw] > 0]).tolist()): S.append((X * 3 // 4 + 8 - (4 if at & 0x800 else 0), Y, raw, at & 15, bool(at & 0x80), bool(at & 0x800), bool(at & 0x8000)))
                        continue
                    if k not in spcache:
                        im = sprite(np.frombuffer(raw, '<u2'))
                        if cut is not None: im = np.where(cut[:, None], 0, im)
                        if wide and not NAMES: im = np.pad(im[:, [0, 1, 3, 4, 5, 7, 8, 9, 11, 12, 13, 15]], ((0, 0), (0, 4)))
                        spcache[k] = (tid(SPR, obj(im)), tuple(np.unique(im[im > 0]).tolist())) if im.any() else None; (LOOK.setdefault(spcache[k][0], im) if spcache[k] else None)
                    if not spcache[k]: continue
                    t, used = spcache[k]; pal = at & 15
                    if not hides and not litset(16 + pal, used): continue
                    if wide and not NAMES: X = round(X * 256 / 341) + 6 - (4 if at & 0x800 else 0)
                    S.append((X, Y, t, pal, bool(at & 0x80), bool(at & 0x800), bool(at & 0x8000)))
    if on and not samesp and wide and NAMES: S = figures(S)
    wi = None; wh = 0; wv = None
    if TITLE:                     # (nothing of what follows for wide pictures: title() below makes it)
        q = P[-1]['bgf'] if P and samebg else s.draw(False)[TOP:TOP + 224, s.window()[0]:][:, :320].astype(np.uint16)
        if not (P and samebg): q[(q & 15 == 0) | (q == 512)] = 0; q = IMG.setdefault(q.tobytes(), q)
        P.append(dict(f=s.frame, full=None, bg={}, sp=S, col=COL.setdefault(col.astype(np.uint16).tobytes(), col.astype(np.uint16)), parts=spread((17, 0, 0), bars), wide=False, win=(8, 247), bgf=q, img=None)); continue
    if wide and samebg and P[-1]['wide']: wi, wh, wv = P[-1]['wideimg'], P[-1]['wideh'], P[-1]['widev']
    elif wide:                    # the background with 256 columns for 341, cut anew below: at fixed places of the original's plane, so that scrolling needs no new tiles
        hs = {v[1] for _, _, v in parts if v[0] & 1}; hx = hs.pop() if len(hs) == 1 else 0; wh = round(hx * 256 / 341); D = np.arange(wh & ~7, (wh + 255 | 7) + 1); X = np.floor((D + .5) * 341 / 256).astype(int) - hx + 16
        vs = {v[2] for _, _, v in parts if v[0] & 1}; ln, wd = s.lines, s.width
        if TWO and len(hs) == 0 and len(vs) == 1 and any(v[0] & 1 for _, _, v in parts):          # the same up and down (the names of the makers): whole rows of the plane
            wv = vs.pop(); ctl = next(l[3] for l in ln if l[3] != 0xFFFF and l[3] & 0x80); s.lines = np.array([[0, hx - 16, wv & ~7, ctl]]); s.width += 32; full = s.draw(False, True)[:232].astype(np.uint8); cut = full[:, X].copy()
            for k in np.flatnonzero(np.diff(X) == 2):          # letters are a dot thin: a stroke in a column that is left out goes to the column beside it
                d = full[:, X[k] + 1]; m = (d & 15 > 0) & (cut[:, k] & 15 == 0); cut[m, k] = d[m]
            if NAMES: wh = 6; cut = full[:, 28:284].copy(); centred(full, cut)
            wi = keep(cut)
        else: s.lines = ln.copy(); s.lines[:, 1] -= 16; s.width += 32; wi = keep(s.draw(False, True)[TOP:TOP + 224][:, X].astype(np.uint8))
        s.lines, s.width = ln, wd
    fu = None                     # a wide picture that stands still, map and sprites together: up to 24 different ones in a stretch are kept, for the smooth way below
    if wide:
        if not P or not P[-1]['wide']: STILL = {}
        if P and P[-1]['wide'] and samebg and samesp: fu = P[-1]['full']
        elif len(STILL) < 25: q = s.draw()[TOP:TOP + 224, s.window()[0]:][:, :320].astype(np.uint16); q[q & 15 == 0] = 0; q[q == 512] = 0; fu = STILL.setdefault(q.tobytes(), q)
    cb = col.astype(np.uint16).tobytes(); P.append(dict(f=s.frame, full=fu, bg=N, sp=S, col=COL.setdefault(cb, col.astype(np.uint16)), parts=parts, bars=bars, wide=wide, win=win, wideimg=wi, wideh=wh, widev=wv, img=s.draw().astype(np.uint16) if CHECK and (s.frame - A) % CHECK == 0 else None))
n = len(P); import resource; mem = lambda: resource.getrusage(resource.RUSAGE_SELF).ru_maxrss // 1024
print(f'{n} pictures, {len(TILE)} tiles, {len(SPR)} sprite pictures; {mem()} MB of memory', flush=True)
# ---- the wide scenes: the background as a picture of 256 columns, cut anew
NONE = {}; wides = [p for p in P if p['wide']]
if wides:
    seen = {}
    for p in wides:
        v0 = p['widev'] or 0; k = (id(p['wideimg']), p['wideh'], v0 >> 3); h = p['wideh']
        if k not in seen:
            N = {}; im = p['wideimg']
            for r in range(im.shape[0] >> 3):
                for c in range(im.shape[1] >> 3):
                    q = im[r * 8:r * 8 + 8, c * 8:c * 8 + 8]
                    if not (q & 15).any(): continue
                    s_, cnt = np.unique(q[(q & 15) > 0] >> 4, return_counts=True); pal = int(s_[cnt.argmax()]); q = np.where((q >> 4 == pal) | (q & 15 == 0), q & 15, 0); N[((v0 >> 3) + r) % 64 * 64 + ((h >> 3) + c) % 64] = (tid(TILE, planes(q)), pal)
            seen[k] = N
        p['bg'] = seen[k] if p["col"][1:].any() else NONE; p['parts'] = spread((17, h - 6, v0), p['bars'])
def pack(groups, count, tries=300):
    import random; rnd = random.Random(1); G = [g for g in groups if not any(g < h for h in groups)]
    for q in range(tries):
        bins = [set() for _ in range(count)]; ok = True
        for g in sorted(G, key=lambda g: -len(g) + (rnd.random() * 3 if q else 0)):
            c = [b for b in bins if len(b | g) <= 15]
            if not c: ok = False; break
            min(c, key=lambda b: (len(b | g) - len(b), -len(b))).update(g)
        if ok: return bins
    return None
# ---- wide pictures that stand still (letters above all): four of the original's narrow dots become three, mixed as a television would, not one of four left out. Everything goes into the map
MIX = np.array([[0, 1, 3], [1, 2, 2], [2, 3, 1]]); NOSP = []
def smooth(R):
    F_ = {id(p['full']): p['full'] for p in R}; cols = list({id(p['col']): p['col'] for p in R}.values()); q = np.arange(240) // 3 * 4; m = MIX[np.arange(240) % 3]; K = {}
    for k, im in F_.items(): a, b = im[:, q + m[:, 0]].astype(int), im[:, q + m[:, 1]].astype(int); K[k] = np.where(a == b, a << 12 | a << 3 | 4, a << 12 | b << 3 | m[:, 2])
    seen_c = np.any([c[:512] != c[0] for c in cols], 0); lit = np.flatnonzero(np.any([(seen_c[im] & (im & 15 > 0)).any(0) for im in F_.values()], 0));          # (what is as black as the ground does not count)
    one = len(lit) > 0 and lit[-1] - lit[0] < 232
    if one:                   # narrow enough to stand there dot for dot: nothing left out, nothing mixed, every colour the original's (the screen of the copyrights: mixed, its thin letters were of uneven greys)
        x0 = 40 if lit[0] >= 40 and lit[-1] < 280 else min(80, max(0, int(lit[0] + lit[-1]) // 2 - 120))
        for k, im in F_.items(): a = im[:, x0:x0 + 240].astype(int); K[k] = a << 12 | a << 3 | 4
    keys = np.unique(np.concatenate([v.ravel() for v in K.values()])); A, B, W = keys >> 12, keys >> 3 & 511, keys & 7; ch = lambda c: np.stack([c >> 3 & 7, c >> 6 & 7, c & 7], 1)
    V = np.concatenate([np.round((ch(c[A].astype(int)) * W[:, None] + ch(c[B].astype(int)) * (4 - W[:, None])) * 31 / 28).astype(int) for c in cols], 1)          # what every mixture does over the stretch: red, green, blue of 0-31
    back = np.concatenate([np.round(ch(c[:1].astype(int)) * 31 / 7).astype(int) for c in cols], 1); U, inv = np.unique(V, axis=0, return_inverse=True); inv = inv.ravel(); none = [i for i in range(len(U)) if (U[i] == back[0]).all()]; num = np.array([0 if i in none else i + 1 for i in range(len(U))])[inv]
    I = {k: num[np.searchsorted(keys, v)] for k, v in K.items()}; cells_ = {}
    for v in I.values():
        for y in range(0, 224, 8):
            for x in range(0, 240, 8): c = v[y:y + 8, x:x + 8]; (cells_.setdefault(c.tobytes(), c) if c.any() else None)
    same = {i + 1: i + 1 for i in range(len(U))}; bins = None; worst = 0; lost = 0
    while True:
        G = {frozenset(same[int(i)] for i in np.unique(c) if i) for c in cells_.values()}; bins = pack(G, 8, 40) if max(map(len, G), default=0) <= 15 else None
        if bins is not None: break
        L = np.array(sorted({x for g in G for x in g})); D = np.abs(U[L - 1][:, None] - U[L - 1][None]).max(2); D[np.tril_indices(len(L))] = 999; i, j = np.unravel_index(D.argmin(), D.shape); worst = max(worst, int(D[i, j])); lost += 1
        if worst > 5 or len(L) > 700: return False
        same = {k: int(L[i]) if v == int(L[j]) else v for k, v in same.items()}
    bins = [sorted(b) for b in bins]; new = {}
    for k, c in cells_.items():
        g = {same[int(i)] for i in np.unique(c) if i}; j = next(i for i, b in enumerate(bins) if g <= set(b)); lut = {i: bins[j].index(same[i]) + 1 for i in map(int, np.unique(c)) if i}; new[k] = (tid(TILE, planes(np.vectorize(lambda i: lut.get(int(i), 0))(c))), 32 + j)
    nb = {}; nc = {}
    for k, v in I.items(): nb[k] = {(y >> 3) * 64 + (x >> 3) + 1: new[c] for y in range(0, 224, 8) for x in range(0, 240, 8) for c in [v[y:y + 8, x:x + 8].tobytes()] if c in new}
    for i, c0 in enumerate(cols):
        c = np.zeros(640, np.uint16); c[:512] = c0[:512]; rgb_ = U[:, i * 3:i * 3 + 3]
        for j, b in enumerate(bins):
            for e_, k in enumerate(b): r_, g_, b_ = (int(x) for x in rgb_[k - 1]); c[(32 + j) * 16 + e_ + 1] = 0x8000 | b_ << 10 | g_ << 5 | r_
        nc[id(c0)] = c
    for p in R: p.update(bg=nb[id(p['full'])], sp=NOSP, all=NOSP, parts=spread((17, 0, 0), p['bars']), win=(8, 247), col=nc[id(p['col'])], img=None)
    print(f'pictures {R[0]["f"]} to {R[-1]["f"]}: {len(F_)} wide pictures {"dot for dot" if one else "made smooth"}, {len(new)} tiles, {len(U)} colours' + (f', {lost} put together with another (at most {worst} of 31 steps apart)' if lost else ''), flush=True); return True
def dots(b): b = np.frombuffer(b, np.uint8); return sum(np.unpackbits(x[:, None], axis=1).astype(int) << k for k, x in enumerate((b[0:16:2], b[1:16:2], b[16::2], b[17::2])))
def groups_of(V, W, tiles, npal, nc):
    """V: per key what it does over time (keys x m), W: how often; tiles: per tile {key: dots} -> colour sets of nc colours: per tile its set, per set {key: number from 1 on}"""
    rnd = np.random.RandomState(1); keys = [np.fromiter(t, int) for t in tiles]; cnt = [np.fromiter(t.values(), float) for t in tiles]; m = np.array([(V[k] * c[:, None]).sum(0) / c.sum() for k, c in zip(keys, cnt)])
    def means(k, w, c0=None):
        X = V[k]
        if len(k) <= nc: return X.copy()
        c = [X[w.argmax()]]; d = ((X - c[0]) ** 2).sum(1)
        while len(c) < nc: j = (d * np.sqrt(w)).argmax(); c.append(X[j]); d = np.minimum(d, ((X - X[j]) ** 2).sum(1))
        c = np.array(c)
        for _ in range(10):
            a = ((X[:, None] - c[None]) ** 2).sum(2).argmin(1)
            for j in range(len(c)):
                z = a == j
                if z.any(): c[j] = (X[z] * w[z, None]).sum(0) / w[z].sum()
        return c
    best = None
    for seed in range(3 if npal > 1 else 1):
        cen = m[rnd.choice(len(m), min(npal, len(m)), False)]
        for _ in range(15): a = ((m[:, None] - cen[None]) ** 2).sum(2).argmin(1); cen = np.array([m[a == j].mean(0) if (a == j).any() else m[rnd.randint(len(m))] for j in range(len(cen))])
        pal = [None] * len(cen)
        for r in range(10):
            for j in range(len(cen)):
                t = np.flatnonzero(a == j)
                if not len(t): continue
                w = np.zeros(len(V)); [np.add.at(w, keys[i], cnt[i]) for i in t]; k = np.flatnonzero(w); pal[j] = means(k, w[k])
            E = np.stack([((V[:, None] - p[None]) ** 2).sum(2).min(1) if p is not None else np.full(len(V), 1e12) for p in pal], 1); T = np.array([(E[k] * c[:, None]).sum(0) for k, c in zip(keys, cnt)]); a = T.argmin(1)
        e = T.min(1).sum()
        if best is None or e < best[0]: best = (e, a.copy(), [p for p in pal])
    e, a, pal = best; print(f'   {len(V)} colours into {npal} sets of {nc}: off by {np.sqrt(e / sum(c.sum() for c in cnt) / (V.shape[1] / 3)):.2f} of 31 steps'); return a, [None if p is None else ((V[:, None] - p[None]) ** 2).sum(2).argmin(1) + 1 for p in pal]
def words(xs):                    # letters stay as they are, dot for dot: {place of a sprite when everything is narrowed: its place at full width}. Sprites side by side (12 dots apart then) are a word and keep their middle
    r = {}; xs = sorted(xs)
    while xs:
        w = [xs[0]]
        while w[-1] + 12 in xs: w.append(w[-1] + 12)
        a = max(8, min(248 - 16 * len(w), w[0] + 6 * len(w) - 8 * len(w))); r.update({x: a + 16 * k for k, x in enumerate(w)}); xs = [x for x in xs if x not in w]
    return r
def placed(at):                   # {(x, y)} -> {(x, y): x at full width}: rows that touch (the lower parts of g) belong together
    r = {}; rows = sorted({y for _, y in at})
    while rows:
        g = [rows[0]]
        while g[-1] + 16 in rows: g.append(g[-1] + 16)
        w = words({x for x, y in at if y in g}); r.update({(x, y): w[x] for x, y in at if y in g}); rows = [y for y in rows if y not in g]
    return r
def title():
    rgb_ = lambda c: np.stack([c >> 3 & 7, c >> 6 & 7, c & 7], -1) * 31 / 7; q = np.arange(240) // 3 * 4; mm = MIX[np.arange(240) % 3]; new = {}; place = {}; line = np.array(Image.open(TITLE).convert('L')) > 128
    runs = []; [runs.append([p]) if not runs or runs[-1][0]['bgf'] is not p['bgf'] else runs[-1].append(p) for p in P]; extra = {}
    for R in runs:
        im = R[0]['bgf']; lit = [p for p in R if rgb_(p['col'][np.unique(im)].astype(int)).any()]
        if not im.any() or not lit: print(f'pictures {R[0]["f"]} to {R[-1]["f"]}: no background'); continue
        a, b = im[:, q + mm[:, 0]].astype(int), im[:, q + mm[:, 1]].astype(int); K = np.where(a == b, a << 12 | a << 3 | 4, a << 12 | b << 3 | mm[:, 2]); ours = any(p['col'][465] for p in R)
        if ours:                  # our own line, dot for dot: its name, then the two values
            for x0, x1, num in ((0, 80, 449), (80, 152, 465), (152, 200, 481)): y, x = np.nonzero(line[:, x0:x1]); K[208 + y, 20 + x0 + x] = num << 12 | num << 3 | 4
        keys, inv = np.unique(K, return_inverse=True); inv = inv.reshape(K.shape); A, B, w = keys >> 12, keys >> 3 & 511, keys & 7; cols = list({id(p['col']): p['col'] for p in R}.values()); u = {id(c): (rgb_(c[A].astype(int)) * w[:, None] + rgb_(c[B].astype(int)) * (4 - w[:, None])) / 4 for c in cols}
        pick = cols if len(cols) < 40 else [cols[i] for i in sorted(set(np.linspace(0, len(cols) - 1, 24).astype(int)) | set(range(len(cols) - 18, len(cols))))]; V = np.concatenate([u[id(c)] for c in pick], 1); dark = ~np.concatenate([u[id(c)] for c in cols], 1).any(1); keep_ = np.flatnonzero(~dark); at = np.full(len(keys), -1); at[keep_] = np.arange(len(keep_))
        cells = {}; [cells.setdefault(inv[y:y + 8, x:x + 8].tobytes(), []).append((y, x)) for y in range(0, 224, 8) for x in range(0, 240, 8)]; C = [(k, np.frombuffer(k, inv.dtype).reshape(8, 8)) for k in cells]; C = [(k, at[c]) for k, c in C]; C = [(k, c) for k, c in C if (c >= 0).any()]
        print(f'pictures {R[0]["f"]} to {R[-1]["f"]}: {len(C)} tiles, {len(cols)} states of the colours'); s_, lut = groups_of(V[keep_], None, [dict(zip(*(z.tolist() for z in np.unique(c[c >= 0], return_counts=True)))) for _, c in C], 8, 15); N = {}; num = np.zeros((8, 15, len(keep_)))
        for (k, c), j in zip(C, s_):
            g = np.where(c >= 0, lut[j][np.maximum(c, 0)], 0); t = tid(TILE, planes(g)); [np.add.at(num, (j, g[c >= 0] - 1, c[c >= 0]), 1)]
            for y, x in cells[k]: N[(y >> 3) * 64 + (x >> 3) + 1] = (t, 32 + j)
        for c in cols:            # every colour in every picture: the mean of the dots that have it
            v = np.einsum('jik,kc->jic', num, u[id(c)][keep_]) / np.maximum(num.sum(2), 1)[..., None]; v = np.clip(np.round(v), 0, 31).astype(int); e_ = np.zeros(640, np.uint16); e_[:512] = c[:512]
            for j in range(8): e_[(32 + j) * 16 + 1:(32 + j) * 16 + 16] = 0x8000 | v[j, :, 2] << 10 | v[j, :, 1] << 5 | v[j, :, 0]
            extra[id(im), id(c)] = e_
        rev = {i: b for b, i in TILE.items()}; has = {v: [v[1] * 16 + int(z) for z in np.unique(dots(rev[v[0]])) if z] for v in set(N.values())}; seen, Ns = {}, {}
        for p in R:               # only what is lit has to be there: the rest can come in time
            p['new'] = e_ = extra[id(im), id(p['col'])]
            if id(e_) not in seen: on = {v for v, z in has.items() if (e_[z] & 0x7FFF).any()}; k = frozenset(on); Ns.setdefault(k, {a: v for a, v in N.items() if v in on} or NONE); seen[id(e_)] = Ns[k]
            p['bg'] = seen[id(e_)]
    GAP = int(os.environ.get('YS_GAP', '8')); now = None                    # the letters come and go in steps of one picture each: more than a step in three pictures does not fit into the vertical blanks
    for i, p in enumerate(P):
        k = {(v[2], v[3]) for v in p['sp']}
        if now is None or k == now[0] or i - now[1] >= GAP or not k or not now[0]: now = (k, i if now is None or k != now[0] else now[1])
        else: p['sp'] = P[i - 1]['sp']
    real = [p['sp'] for p in P]; i = 1          # and there is no room for two whole pictures of the big letters: a step goes over them from left to right, in three parts of three pictures
    while i < n:
        a, b = real[i - 1], real[i]
        if len(a) > 30 and len(b) > 30 and {v[2] for v in a} != {v[2] for v in b}:
            for k, x in ((0, 90), (3, 160)):
                mixed = [v for v in b if v[0] < x] + [v for v in a if v[0] >= x]
                for j in range(i + k, min(n, i + k + 3)): P[j]['sp'] = mixed
            i += 6
        i += 1
    step = lambda p: {v[2] for v in p['sp'] if v[3] == 0}
    for g0 in [i for i in range(1, n) if len(P[i]['bg']) > 2 * len(P[i - 1]['bg']) > 0]:          # the last step of the big letters comes a little later than the console's: a background that appears behind them waits for it
        j = next(i for i in range(g0, n) if step(P[i]) == step(P[min(n - 1, g0 + 20)])); print(f'title: the background of picture {P[g0]["f"]} waits {j - g0} pictures for the letters')
        for i in range(g0, j): P[i].update(bg=P[g0 - 1]['bg'], new=P[g0 - 1].get('new', P[g0 - 1]['col']))
    for pal in sorted({v[3] for p in P for v in p['sp']}):          # the sprites: the same mixing inside each of them, with what lies behind it on the average. The big letters keep sharp edges
        use = [p for p in P if any(v[3] == pal for v in p['sp'])]; text = pal != 0; name = (lambda v: (v[2], v[0])) if text else (lambda v: v[2]); raws = list({name(v): 0 for p in use for v in p['sp'] if v[3] == pal}); ys = [v[1] for p in use for v in p['sp'] if v[3] == pal]; bgc = []; wide_ = placed({(v[0], v[1]) for p in use for v in p['sp'] if v[3] == pal}) if text else {}
        for p in use: r = p['bgf'][max(0, min(ys)):max(ys) + 16, 60:260]; bgc.append(rgb_(p['col'][r].astype(int)).reshape(-1, 3).mean(0))
        code = {}
        for r in raws:
            if text: a = TMP[r[0]].astype(int); code[r] = np.where(a == 0, 0, a << 8 | a << 4 | 4); continue
            g = TMP[r]; x = np.arange(12) // 3 * 4; m = MIX[np.arange(12) % 3]; a, b = g[:, x + m[:, 0]], g[:, x + m[:, 1]]; w = np.repeat(m[None, :, 2], 16, 0); sw = (a == 0) & (b > 0); a, b, w = np.where(sw, b, a), np.where(sw, a, b), np.where(sw, 4 - w, w); (None if text else (b.__setitem__(b == 0, a[b == 0]) if False else None)); one = a == b; b = np.where((b == 0) & (w >= 2) & (not text), a, b); a = np.where((b == 0) & (w < 2) & (not text), 0, a); b = np.where(a == 0, 0, b); one = a == b; code[r] = np.where(a == 0, 0, a << 8 | b << 4 | np.where(one, 4, w))
        ks = np.unique(np.concatenate([c.ravel() for c in code.values()])); ks = ks[ks > 0]; A, B, w = ks >> 8, ks >> 4 & 15, ks & 15; F_ = {}
        for p, bc in zip(use, bgc):
            k = (id(p['col']), bc.round(1).tobytes())
            if k not in F_: c = rgb_(p['col'][256 + pal * 16:][:16].astype(int)); d_ = np.where((B == 0)[:, None], bc[None], c[B]); F_[k] = (c[A] * w[:, None] + d_ * (4 - w[:, None])) / 4
            p.setdefault('spc', {})[pal] = k
        L = list(F_.values()); V = np.concatenate([L[i] for i in sorted(set(np.linspace(0, len(L) - 1, min(len(L), 40)).astype(int)))], 1); cnt = np.zeros(len(ks)); [np.add.at(cnt, np.searchsorted(ks, c[c > 0]), 1) for c in code.values()]
        print(f'sprites with set {pal}: {len(raws)} pictures, lines {min(ys)} to {max(ys)}, {"letters" if text else "big"}, in pictures {use[0]["f"]} to {use[-1]["f"]}'); _, lut = groups_of(V, None, [dict(enumerate(cnt.tolist()))], 1, 15); lut = lut[0]; T = {}
        for r, c in code.items(): g = np.zeros((16, 16), int); z = c > 0; g[:, :c.shape[1]][z] = lut[np.searchsorted(ks, c[z])]; T[r] = tid(SPR, obj(g)) if g.any() else None
        num = np.zeros((15, len(ks))); num[lut - 1, np.arange(len(ks))] = cnt; Q = {}
        for k, v in F_.items(): v = np.clip(np.round(num @ v / np.maximum(num.sum(1), 1)[:, None]), 0, 31).astype(int); Q[k] = 0x8000 | v[:, 2] << 10 | v[:, 1] << 5 | v[:, 0]
        for p in use: p.setdefault('spq', {})[pal] = Q[p['spc'][pal]]
        new[pal] = T; place[pal] = wide_; [print('   line', y, [int(z) for (_, l), z in sorted(wide_.items()) if l == y]) for y in sorted({l for _, l in wide_})]
    memo, mc = {}, {}
    for p in P:
        k = id(p['sp'])
        if k not in memo: memo[k] = (p['sp'], [(place[pal].get((x, y), x), y, new[pal][(r, x) if pal else r], pal, *z) for x, y, r, pal, *z in p['sp'] if new[pal][(r, x) if pal else r] is not None])
        c = p.get('new'); c = (np.concatenate([p['col'][:512], np.zeros(128, np.uint16)]) if c is None else c).copy(); [c.__setitem__(slice(256 + pal * 16 + 1, 256 + pal * 16 + 16), v) for pal, v in p.get('spq', {}).items()]; p['sp'] = memo[k][1]; p['col'] = mc.setdefault(c.tobytes(), c)
if TITLE: from PIL import Image; title()
a = None
for i in range(n + 1):
    on = not TITLE and i < n and P[i]['wide'] and P[i]['full'] is not None and bool(P[i]['col'][1:].any())
    if on and a is None: a = i
    elif not on and a is not None:
        whole = (a == 0 or not P[a - 1]['wide'] or not P[a - 1]['col'][1:].any()) and (i == n or not P[i]['wide'] or not P[i]['col'][1:].any())          # (a stretch that goes on with pictures that were not kept stays as it is)
        (smooth(P[a:i]) if whole and any(p['full'].any() for p in P[a:i]) else None); a = None
TB = [None] * len(TILE); SB = [None] * len(SPR)
for b, i in TILE.items(): TB[i] = b
for b, i in SPR.items(): SB[i] = b
# ---- more colour sets in one picture than the SNES has: the tiles of the whole scene are sorted anew into eight sets of 15 colours. A colour is what it does over the scene (a fade changes it), equal ones are one
def scenes():
    a = None
    for i in range(n + 1):
        on = i < n and bool(P[i]['bg'])
        if on and a is None: a = i
        elif not on and a is not None: yield a, i; a = None
def sets_needed(bg, memo={}):
    if id(bg) not in memo:
        u = {}
        for t, s in bg.values(): u[s] = u.get(s, False) or any(TB[t][17::2])
        memo[id(bg)] = (sum(u.values()) + (len(u) - sum(u.values()) + 1) // 2, bg)
    return memo[id(bg)][0]
for a, z in (scenes() if TWO and not TITLE else ()):
    if max(sets_needed(p['bg']) for p in P[a:z]) <= 8: continue
    cols = list({id(p['col']): p['col'] for p in P[a:z]}.values()); M = np.stack(cols); use = {v for bg in {id(p['bg']): p['bg'] for p in P[a:z]}.values() for v in bg.values()}
    ident = {}; what = {}                       # (set, colour) -> number of what it does; number -> one (set, colour) that does it
    def colour(s, c): k = ident.setdefault(M[:, s * 16 + c].tobytes(), len(ident)); what.setdefault(k, (s, c)); return k
    D = {}
    for t, s in sorted(use): im = dots(TB[t]); D[t, s] = im, {int(c): colour(s, int(c)) for c in np.unique(im[im > 0])}
    same = {k: k for k in what}; lost = 0; bins = None
    while bins is None:
        bins = pack({frozenset(same[k] for k in m.values()) for _, m in D.values()}, 8)
        if bins is None:                        # not without a loss: the two colours that are most alike all the time become one
            L = sorted(set(same.values())); V = np.array([[(int(v) >> 3 & 7, int(v) >> 6 & 7, int(v) & 7) for v in M[:, what[k][0] * 16 + what[k][1]]] for k in L]).reshape(len(L), -1); best = None
            for i in range(len(L)): d = np.abs(V[i + 1:] - V[i]).max(1) * 1000 + np.abs(V[i + 1:] - V[i]).mean(1) if i + 1 < len(L) else np.array([1e9]); j = int(d.argmin()); best = min(best or (1e9, 0, 0), (float(d[j]), L[i], L[min(i + 1 + j, len(L) - 1)]))
            same = {k: best[1] if v == best[2] else v for k, v in same.items()}; lost += 1; worst = best[0] / 1000
    bins = [sorted(b) for b in bins]; new = {}
    for (t, s), (im, m) in D.items():
        g = {same[k] for k in m.values()}; j = next(i for i, b in enumerate(bins) if g <= set(b)); lut = np.zeros(16, int)
        for c, k in m.items(): lut[c] = bins[j].index(same[k]) + 1
        b = planes(lut[im]); i = tid(TILE, b); (TB.append(b) if i == len(TB) else None); new[t, s] = (i, 32 + j)
    nc = {}; nb = {}
    for p in P[a:z]:
        if id(p['col']) not in nc:
            c = np.zeros(640, np.uint16); c[:512] = p['col'][:512]
            for j, b in enumerate(bins):
                for i, k in enumerate(b): c[(32 + j) * 16 + i + 1] = p['col'][what[k][0] * 16 + what[k][1]]
            nc[id(p['col'])] = (c, p['col'])
        if id(p['bg']) not in nb: nb[id(p['bg'])] = ({at: new[v] for at, v in p['bg'].items()}, p['bg'])
        p['col'] = nc[id(p['col'])][0]; p['bg'] = nb[id(p['bg'])][0]
    print(f'pictures {P[a]["f"]} to {P[z - 1]["f"]}: {len(set(s for _, s in use))} colour sets sorted into 8; {len(ident)} colours, {lost} of them put together with another' + (f' (at most {worst:.0f} of 7 steps apart)' if lost else ''), flush=True)
# ---- colour sets: which of the 16 lies in which of our 8, over time
def plan_sets(uses, count):
    """uses: per picture the set of the original's colour sets in sight -> per picture {theirs: ours}"""
    where = {}; r = []; nxt = [dict() for _ in range(n + 1)]
    for i in range(n - 1, -1, -1): nxt[i] = dict(nxt[i + 1]); nxt[i].update({k: i for k in uses[i]})          # (at most 16 entries each)
    for i in range(n):
        for k in sorted(uses[i]):
            if k in where: continue
            free = [j for j in range(count) if j not in where.values()]
            if not free:
                v = max((x for x in where if x not in uses[i]), key=lambda x: nxt[i].get(x, 1 << 30), default=None); assert v is not None, f'too many colour sets in picture {P[i]["f"]}: {sorted(uses[i])}'; free = [where.pop(v)]
            where[k] = free[0]
        r.append(dict(where))
    return r
SETS = {}
def ids(p, part, j):              # the numbers in p[part] at place j, one set for all pictures that share the list (or have an equal one)
    k = (id(p[part]), part, j)
    if k not in SETS: u = frozenset(v[j] for v in (p[part].values() if part == 'bg' else p[part])); SETS[k] = SETS.setdefault((u, 0), u)
    return SETS[k]
def plan_halves():
    """Many of the original's sets use only their colours 1-7: two of them share one of ours, the second as 9-15 (its tiles get 8 added). Per picture {theirs: (ours, 0 low half, 1 high half, 2 whole)}"""
    full = [any(b[17::2]) for b in TB]; memo = {}; U = []
    for p in P:
        k = (id(p['bg']), id(p['b2']))
        if k not in memo:
            u = {16 + v[1]: True for v in p['b2'].values()}
            for t, s in p['bg'].values(): u[s] = u.get(s, False) or full[t]
            memo[k] = u
        U.append(memo[k])
    nxt = [None] * n + [{}]; far = lambda i, k: nxt[i].get(k, 1 << 30)
    for i in range(n - 1, -1, -1): nxt[i] = dict(nxt[i + 1]) if U[i] is not (U[i + 1] if i + 1 < n else None) or i + 1 == n else nxt[i + 1]; (nxt[i].update({k: i for k in U[i]}) if nxt[i] is not nxt[i + 1] else None)
    where = {}; r = []
    for i in range(n):
        u = U[i]
        if i and u is U[i - 1]: r.append(r[-1]); continue
        for k in u:
            if k in where and u[k] and where[k][1] != 2: del where[k]
            elif k in where and not u[k] and where[k][1] == 2: where[k] = (where[k][0], 0)          # its upper half is free again; the tiles stay as they are
        for k in sorted(u, key=lambda k: (not u[k], k)):
            if k in where: continue
            occ = {}
            for q, (a, h) in where.items(): occ.setdefault(a, {})[h] = q
            if u[k]:
                c = [a for a in range(8) if not any(q in u for q in occ.get(a, {}).values())]; assert c, f'too many colour sets in picture {P[i]["f"]}: {u}'
                a = max(c, key=lambda a: min([1 << 31] + [far(i, q) for q in occ.get(a, {}).values()])); [where.pop(q) for q in occ.get(a, {}).values()]; where[k] = (a, 2)
            else:
                c = [(a, h) for a in range(8) for h in (0, 1) if 2 not in occ.get(a, {}) and h not in occ.get(a, {})]
                if c: where[k] = min(c, key=lambda x: (not occ.get(x[0]), x))          # beside another half first
                else:
                    v = max((q for q in where if q not in u), key=lambda q: far(i, q), default=None); assert v is not None, f'too many colour sets in picture {P[i]["f"]}: {u}'; a, h = where.pop(v); where[k] = (a, h & 1)
        r.append(dict(where))
    return r
SHEETY = 10; memo = {}           # film.asm scrolls BG2 so that its cells begin at line SHEETY
for p in P:
    S = p['sp']; p['all'] = S; p['b2'] = NONE
    if len(S) <= 128: continue
    if id(S) not in memo:
        b2 = {}; rest = []
        for v in S:
            c = ((v[1] - SHEETY) // 16 + 1) * 32 + v[0] // 16
            if v[0] % 16 == 0 and (v[1] - SHEETY) % 16 == 0 and v[4] and c not in b2: b2[c] = (v[2], v[3], v[5], v[6])
            else: rest.append(v)
        memo[id(S)] = (S, b2, rest)
    _, p['b2'], p['sp'] = memo[id(S)]; assert len(p['sp']) <= 128, f'{len(p["sp"])} sprites in picture {p["f"]}'; p['parts'] = [(a, z, (tm | (tm >> 4 & 1) << 1, hx, vy)) for a, z, (tm, hx, vy) in p['parts']]
if memo: print(f'{sum(p["b2"] is not NONE for p in P)} pictures with their sprites on BG2')
# ---- the SNES draws 34 pieces of 8 dots on a line and leaves out the FIRST sprites when there are more (the original: 16 sprites, and the last are left out: these are here with empty lines, but they count).
# So the ones with empty lines go to the front of the list, where the picture stays the same by it
def line_up(S):
    if len(S) < 17: return S, 0, 0
    n = len(S); x = np.array([v[0] for v in S]); y = np.array([v[1] for v in S]); g = []
    for v in S: im = LOOK[v[2]]; im = im[:, ::-1] if v[5] else im; g.append(np.where(im > 0, (im[::-1] if v[6] else im).astype(int) + v[3] * 16 + 256 * v[4], 0))
    d = np.zeros(260, int); np.add.at(d, np.maximum(y, 0), 1); np.add.at(d, np.maximum(y + 16, 0), -1); L = np.flatnonzero(np.cumsum(d)[:224] > 16); piece = [(x + o > -8) & (x + o < 256) for o in (0, 8)]
    if not len(L): return S, 0, 0
    def look(order, real):        # the crowded lines as they come out
        r = np.zeros((len(L), 288), int)
        for q, l in enumerate(L):
            I = [i for i in order if y[i] <= l < y[i] + 16]; k = 0; I = I[:32] if real else I
            for i in I[::-1]:
                for j in (0, 1):
                    if not piece[j][i]: continue
                    k += 1
                    if real and k > 34: continue
                    b = g[i][l - y[i], j * 8:j * 8 + 8]; a = x[i] + j * 8 + 16; r[q, a:a + 8] = np.where(b > 0, b, r[q, a:a + 8])
        return r[:, 16:272]
    order = list(range(n)); want = look(order, False); bad = int((look(order, True) != want).sum()); first = bad
    if not bad: return S, 0, 0
    empty = {i: sum(not g[i][l - y[i]].any() for l in L if y[i] <= l < y[i] + 16) for i in order}
    for i in sorted((i for i in order if empty[i]), key=lambda i: -empty[i]):          # one after the other, if it does no harm
        if not bad: break
        o = [i] + [k for k in order if k != i]; b = int((look(o, True) != want).sum())
        if b <= bad: order, bad = o, b
    return [S[i] for i in order], first, bad
if not TITLE:
    lined = {}; many = [0, 0]
    for p in P:
        k = id(p['sp'])
        if k not in lined: lined[k] = (p['sp'], line_up(p['sp']))
        q = lined[k][1]; p['sp'] = q[0]; many[0] += q[1] > 0; many[1] += q[2] > 0
    if many[0]: print(f'{many[0]} pictures with more sprites on a line than the SNES draws: put in another order, {many[1]} still lack something')
bgs = plan_halves(); memo = {}; HIGH = {}
def high(t):                      # the tile with 8 added to its colours
    if t not in HIGH: b = bytearray(TB[t]); m = [b[y * 2] | b[y * 2 + 1] | b[16 + y * 2] for y in range(8)]; [b.__setitem__(17 + y * 2, m[y]) for y in range(8)]; b = bytes(b); HIGH[t] = tid(TILE, b); (TB.append(b) if HIGH[t] == len(TB) else None)
    return HIGH[t]
for i, p in enumerate(P):         # from here on: tile as it lies in our memory, our colour set
    k = (id(p['bg']), tuple(sorted((s, bgs[i][s]) for s in {v[1] for v in p['bg'].values()}))) if not i or p['bg'] is not old_bg or bgs[i] is not bgs[i - 1] else k; old_bg = p['bg']
    if k not in memo: memo[k] = (p['bg'], {a: (high(t) if bgs[i][s][1] == 1 else t, bgs[i][s][0]) for a, (t, s) in p['bg'].items()})
    p['bg'] = memo[k][1]
print(f'{len(HIGH)} tiles in two colourings; {mem()} MB of memory', flush=True)
sps = plan_sets([ids(p, 'sp', 3) for p in P], 8)
# ---- places in the video memory, loading times
other = [64] * n                     # what the map, colours and sprite lists take: known after the first try
for attempt in range(4):
    room = [BUDGET - o for o in other]
    def plan_places(needs, count, size):
        """needs: per picture the set of ids -> [(picture, id, place)] loads, and per picture {id: place}"""
        use = {}
        for i, u in enumerate(needs):
            for k in u: use.setdefault(k, []).append(i)
        ptr = {k: 0 for k in use}; place = {}; owner = [None] * count; free_from = [0] * count; loads = []; where = []; late = 0
        import bisect
        for i in range(n):
            new = sorted(k for k in needs[i] if k not in place)
            for k in new:
                best = None
                for j in range(count):
                    o = owner[j]
                    if o is None: sc = (2, -free_from[j]); lastuse = free_from[j]
                    else:
                        u = use[o]; x = bisect.bisect_left(u, i)
                        if x < len(u) and u[x] == i: continue
                        lastuse = u[x - 1] + 1 if x else 0; sc = (1, u[x] if x < len(u) else 1 << 30)
                        if x == len(u): sc = (1, (1 << 30) + (i - lastuse))
                    if best is None or sc > best[0]: best = (sc, j, lastuse)
                assert best, f'no place in picture {P[i]["f"]}: {len(needs[i])} needed'; _, j, lo = best
                t = i
                while t > lo and room[t] < size + ENTRY: t -= 1
                if room[t] < size + ENTRY:                         # no room since the place got free: as early as it can be
                    late += 1; t = i
                room[t] -= size + ENTRY; o = owner[j]
                if o is not None: del place[o]
                owner[j] = k; place[k] = j; loads.append((t, k, j)); free_from[j] = i
            where.append(where[-1] if i and needs[i] is needs[i - 1] and not new else {k: place[k] for k in needs[i]})
        return loads, where, late
    bgl, bgw, l1 = plan_places([ids(p, 'bg', 0) for p in P], BGN - 1, 32); spl, spw, l2 = plan_places([ids(p, 'all', 2) for p in P], min(SPN, 127), 128)
    print(f'tiles: {len(bgl)} loads ({l1} without room), sprites: {len(spl)} loads ({l2} without room); most in one picture {BUDGET - 64 - min(room)} bytes')
    # ---- per picture: map words, colours, sprite list, line table
    mapv = np.zeros(4096, np.uint16); map2 = np.zeros(1024, np.uint16); cg = np.zeros(256, np.uint16); oam = None; tab = None; seen_ = None; ops = [[] for _ in range(n)]; blob = bytearray(); known = {}
    def data(b):
        if b not in known: known[b] = len(blob); blob.extend(b)
        return known[b]
    def snesmap(at): r, c = at >> 6, at & 63; return 0x400 * ((r >> 5) * 2 + (c >> 5)) + (r & 31) * 32 + (c & 31)
    for kind, L, B_, size in (('T', bgl, TB, 32), ('S', spl, SB, 128)):
        byt = {}
        for t, k, j in L: byt.setdefault(t, []).append((j, k))
        for t, q in byt.items():
            q.sort(); run = [q[0]]
            for a, b in zip(q, q[1:] + [(None, None)]):
                if kind == 'T' and b[0] == a[0] + 1: run.append(b); continue
                if kind == 'T': ops[t].append(('V', 0x2000 + (run[0][0] + 1) * 16, data(b''.join(TB[x[1]] for x in run)), 32 * len(run)))
                else:
                    for j, k in run: r = 0x6000 + (j >> 3) * 0x200 + (j & 7) * 0x20; ops[t].append(('S', r, data(SB[k]), 128))
                run = [b]
    stat = dict(map=0, col=0, oam=0, tab=0)
    for i, p in enumerate(P):
        want = {snesmap(a): (bgw[i][t] + 1) | pal << 10 for a, (t, pal) in p['bg'].items()}; ch = {a: v for a, v in want.items() if mapv[a] != v}
        vis = np.zeros(4096, bool)                               # cells that are in sight but empty now
        for a, z, (tm, hx, vy) in p['parts']:
            if tm & 1:
                for r in range((a + vy) >> 3, ((z - 1 + vy) >> 3) + 1):
                    for c in range((hx + p['win'][0]) >> 3, ((hx + p['win'][1]) >> 3) + 1): vis[snesmap((r % 64) * 64 + c % 64)] = True
        for a in np.flatnonzero(vis & (mapv != 0)).tolist():
            if a not in want: ch[a] = 0
        ks = sorted(ch); k = 0
        while k < len(ks):
            z = k
            while z + 1 < len(ks) and ks[z + 1] - ks[z] <= 140: z += 1
            seg = [int(ch.get(a, mapv[a])) for a in range(ks[k], ks[z] + 1)]; b = struct.pack(f'<{len(seg)}H', *seg); ops[i].append(('V', ks[k], data(b), len(b))); mapv[ks[k]:ks[z] + 1] = seg; stat['map'] += len(b); k = z + 1
        if p['b2']:
            w2 = np.zeros(1024, np.uint16); w2[:480] = 494          # an empty cell needs an empty picture: place 127, never used for anything else
            for c, (t, pal, fx, fy) in p['b2'].items(): j = spw[i][t]; w2[c] = (j >> 3) * 32 + (j & 7) * 2 | bgs[i][16 + pal][0] << 10 | 0x2000 | fx << 14 | fy << 15
            d = np.flatnonzero(w2 != map2)
            if len(d): b = w2[d[0]:d[-1] + 1].tobytes(); ops[i].append(('V', 0x1000 + int(d[0]), data(b), len(b))); stat['map'] += len(b); map2 = w2
        c2 = cg.copy(); c2[0] = bgr(p['col'][0])
        for th, (us, h) in ((x, y) for x, y in bgs[i].items() if x * 16 < len(p["col"])): a, z = ((us * 16 + 1, 7), (us * 16 + 9, 7), (us * 16 + 1, 15))[h]; c2[a:a + z] = bgr(p['col'][th * 16 + 1:th * 16 + 1 + z])
        for th, us in sps[i].items(): c2[128 + us * 16 + 1:128 + us * 16 + 16] = bgr(p['col'][256 + th * 16 + 1:256 + th * 16 + 16])
        d = np.flatnonzero(c2 != cg)
        if len(d): b = c2[d[0]:d[-1] + 1].tobytes(); ops[i].append(('C', int(d[0]), data(b), len(b))); stat['col'] += len(b); cg = c2
        o = bytearray(); hi = 0; nb = 0; hb = bytearray(32)
        for X, Y, t, pal, front, fx, fy in p['sp'][:128]:
            j = spw[i][t]; tile = (j >> 3) * 32 + (j & 7) * 2; o += struct.pack('<4B', X & 255, Y & 255, tile & 255, tile >> 8 | sps[i][pal] << 1 | (3 if front else 1) << 4 | fx << 6 | fy << 7); hb[nb >> 2] |= ((X >> 8 & 1) | 2) << (nb & 3) * 2; nb += 1
        m = nb
        o = bytes(o); key = (o, bytes(hb))
        if key != oam:                                                  # only the sprites that changed: runs, gaps of two are cheaper sent along
            a0, h0 = oam or (b'\0\xf0\0\0' * 128, bytes(32)); a1 = (o + b'\0\xf0\0\0' * 128)[:512]; h1 = bytes(hb); a0 = (a0 + b'\0\xf0\0\0' * 128)[:512]
            for x0, x1, base, step in ((a0, a1, 0, 4), (h0, h1, 512, 2)):
                d = [k for k in range(0, len(x1), step) if x0[k:k + step] != x1[k:k + step]]; k = 0
                while k < len(d):
                    z = k
                    while z + 1 < len(d): z += 1
                    b = x1[d[k]:d[z] + step]; ops[i].append(('O', (base + d[k]) // 2, data(b), len(b))); stat['oam'] += len(b); k = z + 1
            oam = key
        pt = b''.join(struct.pack('<3BHH', min(127, z - a), 0, tm, hx & 0x3FF, (vy - 1) & 0x3FF) if z - a <= 127 else struct.pack('<3BHH', 127, 0, tm, hx & 0x3FF, (vy - 1) & 0x3FF) + struct.pack('<3BHH', z - a - 127, 0, tm, hx & 0x3FF, (vy - 1) & 0x3FF) for a, z, (tm, hx, vy) in p['parts'])
        if p['win'] != seen_: seen_ = p['win']; ops[i].append(('W', seen_[0] | seen_[1] << 8, 0, 0))
        if pt != tab: ops[i].append(('L', len(pt) // 7, data(pt), len(pt))); tab = pt
    busy = [sum(o[3] + ENTRY for o in q if o[0] not in 'LW') for q in ops]
    now = [sum(o[3] + ENTRY for o in q if o[0] in 'CO' or o[0] == 'V' and o[1] < 0x2000) for q in ops]; over = sum(b > BUDGET for b in busy)
    if not over or all(a >= b for a, b in zip(other, now)): break
    other = [max(a, b) for a, b in zip(other, now)]
if TITLE: print('too much in', [(P[i]['f'], b, ''.join(o[0] for o in ops[i])[:30]) for i, b in enumerate(busy) if b > BUDGET])
def title_end():
    """what does not fit into one vertical blank goes over the next ones, everything after it comes later (the title is silent). The states of the menu become lists of colours -> frames, ops, title"""
    pause, menu, states = [int(x) for x in open(src[:-4] + '.txt').read().split()]; fr, op, at, late = [], [], {}, 0; cg = np.zeros(256, '<u2'); snap = []
    for p, q in zip(P, ops):
        for o in q:
            if o[0] == 'C': b = np.frombuffer(bytes(blob[o[2]:o[2] + o[3]]), '<u2'); cg[o[1]:o[1] + len(b)] = b
        if p['f'] >= menu: snap.append(cg.copy())
        if p['f'] > menu: continue
        parts = [[]]; w = 0
        for o in sorted(q, key=lambda o: 0 if o[0] == 'S' or o[0] == 'V' and o[1] >= 0x2000 else 1):
            if parts[-1] and w + o[3] + ENTRY > BUDGET: parts.append([]); w = 0
            parts[-1].append(o); w += o[3] + ENTRY
        for k, z in enumerate(parts): fr.append(p['f'] + late + k); op.append(z)
        late += len(parts) - 1; at[p['f']] = p['f'] + late
    assert len(snap) == states; ix = np.flatnonzero((np.stack(snap) != snap[0]).any(0)); print(f'title: {late} pictures longer, waits at {at[pause]}, ends at {at[menu]}; {len(ix)} colours change in the menu, largest picture {max(sum(o[3] + ENTRY for o in q) for q in op)}')
    return fr, op, dict(pause=at[pause], index=ix.tolist(), states=[s[ix].tolist() for s in snap])
size = 2 * n + sum(7 * len(q) for q in ops)
print(f'data {len(blob) / 1024:.0f} KB, lists {size / 1024:.0f} KB; largest picture {max(busy)} bytes (over {BUDGET}: {sum(b > BUDGET for b in busy)}), most entries in one {max(map(len, ops))}; map {stat["map"] // 1024} KB, colours {stat["col"] // 1024} KB, sprite lists {stat["oam"] // 1024} KB before sharing')
print(f'{mem()} MB of memory at most'); import pickle; fr, op, ti = title_end() if TITLE else ([p['f'] for p in P], ops, None); pickle.dump(dict(ops=op, blob=bytes(blob), frames=fr, title=ti), open(out + '.pickle', 'wb'))
# ---- the check: a SNES that only knows the transfers
if CHECK:
    V = bytearray(65536); C = np.zeros(256, np.uint16); O = bytearray(544); O[0:512] = b'\0\xf0\0\0' * 128; lt = b''; wn = (0, 255); worst = []; tot = 0; bad = 0
    def draw():
        v = np.frombuffer(bytes(V), np.uint8); mp = np.frombuffer(bytes(V[:8192]), '<u2'); im = np.zeros((224, 256), int); m2 = np.frombuffer(bytes(V[0x2000:0x2800]), '<u2'); y = 0; tms = np.zeros(224, int)
        for k in range(0, len(lt), 7):
            cnt, _, tm, hx, vy = struct.unpack_from('<3BHH', lt, k)
            for L in range(y, min(224, y + cnt)):
                tms[L] = tm
                if not tm & 3: continue
                r = (L + 1 + vy) & 511; xs = (np.arange(256) + hx) & 511; w = mp[0x400 * ((r >> 8) * 2 + (xs >> 8)) + (r >> 3 & 31) * 32 + (xs >> 3 & 31)].astype(int); a = 0x4000 + (w & 0x3FF) * 32 + (r & 7) * 2; sh = 7 - (xs & 7); c = sum((v[a + q].astype(int) >> sh & 1) << k2 for k2, q in enumerate((0, 1, 16, 17))); im[L] = np.where(c > 0, (w >> 10 & 7) * 16 + c, 0)
                if not tm & 1: im[L] = 0
                if tm & 2:
                    r = L + 16 - SHEETY; xs = np.arange(256); w = m2[(r >> 4) * 32 + (xs >> 4)].astype(int); u = np.where(w & 0x4000, 15 - (xs & 15), xs & 15); q = np.where(w & 0x8000, 15 - (r & 15), r & 15)
                    a = 0xC000 + ((w & 0x3FF) + (q >> 3) * 16 + (u >> 3)) * 32 + (q & 7) * 2; sh = 7 - (u & 7); c = sum((v[a + z].astype(int) >> sh & 1) << k2 for k2, z in enumerate((0, 1, 16, 17))); im[L] = np.where(c > 0, (w >> 10 & 7) * 16 + c, im[L])
            y += cnt
        sp = np.zeros((224, 256), int); front = np.zeros((224, 256), bool)
        for q in range(127, -1, -1):
            x, yy, t, a = O[q * 4:q * 4 + 4]; h = O[512 + (q >> 2)] >> (q & 3) * 2 & 3; x -= (h & 1) * 256; yy = yy if yy < 0xF0 else yy - 256; t |= (a & 1) << 8
            if yy >= 224: continue
            cell = np.zeros((16, 16), int)
            for ty in (0, 1):
                for tx in (0, 1): b = v[0xC000 + (t + ty * 16 + tx) * 32:][:32]; cell[ty * 8:ty * 8 + 8, tx * 8:tx * 8 + 8] = sum(np.unpackbits(b[o:o + 16 if o < 16 else 32][0:16:2][:8][:, None], axis=1).astype(int) << k2 for k2, o in enumerate((0, 1, 16, 17)))
            if a & 0x40: cell = cell[:, ::-1]
            if a & 0x80: cell = cell[::-1]
            for ly in range(16):
                Y = yy + ly
                if 0 <= Y < 224 and tms[Y] & 16: X = np.arange(16) + x; ok = (X >= 0) & (X < 256) & (cell[ly] > 0); sp[Y, X[ok]] = 128 + (a >> 1 & 7) * 16 + cell[ly][ok]; front[Y, X[ok]] = a >> 4 & 3 == 3
        z = C[np.where((sp > 0) & (front | (im == 0)), sp, im)]; z[:, :wn[0]] = 0; z[:, wn[1] + 1:] = 0; return z
    for i in range(n):
        for o in ops[i]:
            b = blob[o[2]:o[2] + o[3]]
            if o[0] == 'V': V[o[1] * 2:o[1] * 2 + len(b)] = b
            elif o[0] == 'S': V[o[1] * 2:o[1] * 2 + 64] = b[:64]; V[o[1] * 2 + 512:o[1] * 2 + 576] = b[64:]
            elif o[0] == 'C': C[o[1]:o[1] + len(b) // 2] = np.frombuffer(bytes(b), '<u2')
            elif o[0] == 'O': O[o[1] * 2:o[1] * 2 + len(b)] = b
            elif o[0] == 'W': wn = (o[1] & 255, o[1] >> 8)
            else: lt = bytes(b)
        if P[i]['img'] is not None and P[i]['wide']:           # not dot by dot: the colours of the nearest column, one set per tile
            q = P[i]['img'][TOP:TOP + 224][:, PICK]; ref = np.where(q == 512, 0, bgr(P[i]['col'][np.where(q & 15 == 0, 0, q)])); z = draw() != ref; wd_ = globals().setdefault('WD', []); wd_.append((int(z.sum()), int(((ref > 0) & z).sum()), P[i]['f']))
        elif P[i]['img'] is not None:
            q = P[i]['img'][TOP:TOP + 224, :256]; ref = np.where(q == 512, 0, bgr(P[i]['col'][np.where(q & 15 == 0, 0, q)])); z = draw() != ref; d = int(z.sum()); tot += 1; (d and d < 40 and bad < 4 and print("  picture", P[i]["f"], "dots", [(int(x), int(y), int(q[y, x]), hex(draw()[y, x])) for y, x in zip(*np.nonzero(z))][:10])); bad += d > 0; worst.append((d, P[i]["f"])); (d >= 40 and bad < 3 and print("  picture", P[i]["f"], "area x", np.nonzero(z)[1].min(), np.nonzero(z)[1].max(), "y", np.nonzero(z)[0].min(), np.nonzero(z)[0].max(), "wanted", np.unique(q[z], return_counts=True)[0][:12], "sprites", len(P[i]["sp"]), P[i]["sp"][:3], "parts", P[i]["parts"]))
    worst.sort(reverse=True); print(f'check: {tot} pictures drawn from the transfers, {tot - bad} equal in every dot; worst: {worst[:6]}')
    if 'WD' in globals(): print(f'      {len(WD)} wide pictures: dots that differ from the nearest column (most, of 57344): {sorted(WD, reverse=True)[:5]}')
