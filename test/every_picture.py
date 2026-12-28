#!/usr/bin/env python3
"""every_picture.py FILM.bin FILM.pickle FIRST LAST [SHEET.png]   EVERY picture of a cutscene: drawn from the transfers that go to the SNES (nothing else) against the console's, dot by dot, background, sprites and letters.
Scenes of the console's normal width have to be equal in every dot. Wide ones (341 dots, ours has 256) are measured against the best narrowing there is, tile by tile. What does not fit is listed as stretches with the place on the screen; SHEET: the worst of them, console left, ours right"""
import os, pickle, struct, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../port'); from film_look import Film
from PIL import Image, ImageDraw
src, pk, A, B = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]); q = pickle.load(open(pk, 'rb')); blob = q['blob']; E = np.array([v * 31 // 7 for v in range(8)]); SHEET = 10
class Snes:
    def __init__(s): s.v = np.zeros(0x10000, np.uint8); s.t = np.zeros((2048, 8, 8), np.uint8); s.cg = np.zeros(256, '<u2'); s.o = np.zeros(544, np.uint8); s.o[1:512:4] = 0xF0; s.parts = [(224, 0, 0, 0)]; s.win = (0, 255)
    def put(s, a, b):
        s.v[a * 2:a * 2 + len(b)] = b; t0, t1 = a >> 4, (a * 2 + len(b) + 31) >> 5
        if t1 > 0x200: t0 = max(t0, 0x200); d = s.v[t0 * 32:t1 * 32].reshape(-1, 32); s.t[t0:t1] = sum(np.unpackbits(d[:, k][:, :, None], axis=2) << i for i, k in enumerate((slice(0, 16, 2), slice(1, 16, 2), slice(16, 32, 2), slice(17, 32, 2))))
    def do(s, ops):
        for o in ops:
            b = np.frombuffer(blob, np.uint8, o[3], o[2]) if o[3] else None
            if o[0] == 'V': s.put(o[1], b)
            elif o[0] == 'S': s.put(o[1], b[:64]); s.put(o[1] + 0x100, b[64:])
            elif o[0] == 'C': s.cg[o[1]:o[1] + len(b) // 2] = b.view('<u2') if b.flags.aligned else np.frombuffer(b.tobytes(), '<u2')
            elif o[0] == 'O': s.o[o[1] * 2:o[1] * 2 + len(b)] = b
            elif o[0] == 'W': s.win = (o[1] & 255, o[1] >> 8)
            elif o[0] == 'L': s.parts = [(c, tm, hx, vy) for c, _, tm, hx, vy in struct.iter_unpack('<3BHH', b.tobytes())]          # (layers $80: a black bar)
    def limits(s, tmv):           # what the SNES leaves out: of the sprites on a line the first 32 count, and of these, from the last to the first, 34 pieces of 8 dots are fetched -> {sprite: lines x halves that are missing}
        o = s.o[:512].reshape(128, 4).astype(int); h = np.unpackbits(s.o[512:], bitorder='little').reshape(128, 2).astype(int); x = o[:, 0] - 256 * h[:, 0]; y = o[:, 1] - 256 * (o[:, 1] > 240); on = (x > -16) & (x < 256) & (h[:, 1] > 0) & (y < 224); r = {}
        d = np.zeros(242, int); np.add.at(d, np.maximum(y[on], 0), 1); np.add.at(d, np.maximum(y[on] + 16, 0), -1); d = np.cumsum(d)[:224]
        for l in np.flatnonzero((d > 16) & (tmv & 16 > 0)):
            I = np.flatnonzero(on & (y <= l) & (l < y + 16)); [r.setdefault(i, np.zeros((16, 2), bool)).__setitem__(l - y[i], True) for i in I[32:]]; k = 0
            for i in I[:32][::-1]:
                for j in (0, 1):
                    if -8 < x[i] + 8 * j < 256: k += 1; (r.setdefault(i, np.zeros((16, 2), bool)).__setitem__((l - y[i], j), True) if k > 34 else None)
        return r
    def draw(s):
        im = np.zeros((224, 256), int); m = np.frombuffer(s.v[:0x4000].tobytes(), '<u2').astype(int); y = 0; xs = np.arange(256); spr = np.zeros((224, 256), int); pri = np.zeros((224, 256), int); tmv = np.zeros(224, int)
        for c, tm, hx, vy in s.parts:
            ys = np.arange(y, min(224, y + c)); y += c
            if not len(ys): break
            tmv[ys] = tm
            if tm & 1: Y = (ys + vy + 1) & 511; X = (xs + hx) & 511; w = m[((Y >> 8) * 0x800 + (Y >> 3 & 31) * 32)[:, None] + ((X >> 8) * 0x400 + (X >> 3 & 31))[None]]; g = s.t[0x200 + (w & 1023), (Y & 7)[:, None], (X & 7)[None]]; im[ys] = np.where(g > 0, (w >> 10 & 7) * 16 + g, 0)
        two = np.zeros((224, 256), bool)
        if (tmv & 2).any(): Y = (np.arange(224) + 6) & 511; w = m[0x1000 + (Y >> 4 & 31)[:, None] * 32 + (xs >> 4)[None]]; px = np.where(w >> 14 & 1, 15 - (xs & 15)[None], (xs & 15)[None]); py = np.where(w >> 15, 15 - (Y & 15)[:, None], (Y & 15)[:, None]); g = s.t[0x600 + (w & 1023) + (py >> 3) * 16 + (px >> 3), py & 7, px & 7]; g = np.where((tmv & 2)[:, None] > 0, g, 0); two = g > 0; im = np.where(two, (w >> 10 & 7) * 16 + g, im)
        gone = s.limits(tmv)
        for i in range(127, -1, -1):
            x, yy, t, a = (int(k) for k in s.o[i * 4:i * 4 + 4]); h = int(s.o[512 + i // 4]) >> i % 4 * 2 & 3; x -= 256 * (h & 1)
            if 224 <= yy < 241 or x <= -16 or not h & 2: continue
            t |= (a & 1) << 8; g = np.vstack([np.hstack([s.t[0x600 + t + d] for d in r]) for r in ((0, 1), (16, 17))]); g = g[:, ::-1] if a & 64 else g; g = g[::-1] if a & 128 else g; g = np.where(np.repeat(gone[i], 8, 1), 0, g) if i in gone else g; yy -= 256 * (yy > 240); y0, y1, x0, x1 = max(0, -yy), min(16, 224 - yy), max(0, -x), min(16, 256 - x); g = g[y0:y1, x0:x1]; z = (slice(yy + y0, yy + y1), slice(x + x0, x + x1)); k = g > 0; spr[z] = np.where(k, 128 + (a >> 1 & 7) * 16 + g, spr[z]); pri[z] = np.where(k, a >> 4 & 3, pri[z])
        spr[(tmv & 16) == 0] = 0; out = np.where((spr > 0) & ((pri == 3) | (im == 0)), spr, im); c = s.cg[out].astype(int); c[:, :s.win[0]] = 0; c[:, s.win[1] + 1:] = 0; r = np.stack([c & 31, c >> 5 & 31, c >> 10 & 31], 2); r[(tmv & 0x80) > 0] = 0; return r
S = Snes(); at = 0; fr = q['frames']; ti = q.get('title'); late = 0; stats = {}; bad = []; keep = []; last = None; n = 0; lw = None
MIX = np.array([[0, 1, 3], [1, 2, 2], [2, 3, 1]]); p4 = np.arange(240) // 3 * 4; mm = MIX[np.arange(240) % 3]; lin = (np.arange(256) + .5) * 341 / 256 - .5
def wide_ideals(s):               # the two ways the converter has: mixed 4 into 3 inside the window; the whole line 341 into 256
    d = s.draw(); f = lambda im: (lambda c: np.stack([c >> 3 & 7, c >> 6 & 7, c & 7], 2) * 31 / 7)(s.colours(np.where((im & 15 == 0) | (im == 512), 0, im))); w = f(d[9:233, s.window()[0]:][:, :320]); a = np.zeros((224, 256, 3)); a[:, 8:248] = (w[:, p4 + mm[:, 0]] * mm[:, 2][None, :, None] + w[:, p4 + mm[:, 1]] * (4 - mm[:, 2])[None, :, None]) / 4
    b = np.zeros((224, 256, 3)); b[:, 8:248] = w[:, 40:280]; g = f(d[9:233]); i = np.clip(np.floor(lin).astype(int), 0, 339); u = (lin - i)[None, :, None]; c = g[:, i] * (1 - u) + g[:, i + 1] * u; c[:, :6] = 0; c[:, 246:] = 0; return {'mixed': a, 'dot for dot': b, 'whole line': c}
for s in Film(src):
    if s.frame > B: break
    if s.frame < A: continue
    while at < len(fr) and fr[at] <= s.frame + late: S.do(q['ops'][at]); at += 1
    key = (bool(s.dvram), len(s.dsat), len(s.dcol), s.lines.tobytes(), s.reg.tobytes() if hasattr(s.reg, 'tobytes') else tuple(s.reg)); same = last is not None and not s.dvram and not len(s.dsat) and not len(s.dcol) and key[3:] == last[1][3:] and (at < 1 or fr[at - 1] != s.frame or not q['ops'][at - 1]); n += 1
    if same: last[0][1] += 1; continue
    ours = S.draw(); wide = s.width > 300
    if not wide: c = s.colours(s.draw()[9:233, :256]); con = np.stack([E[c >> 3 & 7], E[c >> 6 & 7], E[c & 7]], 2); d = np.abs(con - ours).max(2); miss = d > 0; kind = 'normal'
    else:
        I = wide_ideals(s); e = {k: np.sqrt(((v - ours) ** 2).mean()) for k, v in I.items()}; kind = min(e, key=e.get); con = I[kind]; t = np.sqrt(((con - ours) ** 2).reshape(28, 8, 32, 8, 3).mean((1, 3, 4))); miss = np.kron(t > float(os.environ.get('YS_TILE', '5')), np.ones((8, 8), bool))
    k = int(miss.sum()); st = stats.setdefault(kind, [0, 0, 0, 0.]); st[0] += 1; st[1] += k > 0; st[2] += k; st[3] = max(st[3], 0 if not wide else float(t.max())); lw = [s.frame, 1]; last = (lw, key)
    if k:
        y, x = np.nonzero(miss); box = (int(x.min()), int(y.min()), int(x.max()), int(y.max()))
        if bad and s.frame - bad[-1][1] <= 2 and bad[-1][3] == kind: b = bad[-1]; b[1] = s.frame; b[4] += 1; b[5] = (min(b[5][0], box[0]), min(b[5][1], box[1]), max(b[5][2], box[2]), max(b[5][3], box[3])); new = k > b[2]; b[2] = max(b[2], k)
        else: bad.append([s.frame, s.frame, k, kind, 1, box, None]); new = True
        if new: bad[-1][6] = np.hstack([np.clip(con, 0, 31) * 255 / 31, np.full((224, 2, 3), 90), ours * 255 / 31]).astype(np.uint8); bad[-1].append(s.frame)
print(f'{os.path.basename(pk)}: {n} pictures, {sum(v[0] for v in stats.values())} different ones compared'); [print(f'   {k}: {v[0]} compared, {v[0] - v[1]} {"equal in every dot" if k == "normal" else "with every tile right"}, {v[1]} not ({v[2]} dots together)' + (f', worst tile {v[3]:.1f} of 31 steps' if k != 'normal' else '')) for k, v in stats.items()]
for b in bad[:int(os.environ.get('YS_LIST', '30'))]: print(f'   pictures {b[0]} to {b[1]} ({b[3]}): up to {b[2]} dots, in {b[4]} of them, at x {b[5][0]}-{b[5][2]}, y {b[5][1]}-{b[5][3]}')
print(f'   {len(bad)} stretches: ' + ('RIGHT' if not bad else 'LOOK AT THEM'))
if len(sys.argv) > 5 and bad:
    L = sorted(bad, key=lambda b: -b[2] * min(b[4], 30))[:12]; o = Image.new('RGB', (2 * 520, 240 * -(-len(L) // 2)), (40, 40, 40)); d = ImageDraw.Draw(o)
    for i, b in enumerate(sorted(L)): o.paste(Image.fromarray(b[6]), (i % 2 * 520, i // 2 * 240 + 12)); d.text((i % 2 * 520 + 2, i // 2 * 240), f'{b[7]} ({b[0]}-{b[1]}) {b[3]} {b[2]} dots at {b[5]}', fill=(255, 255, 0))
    o.save(sys.argv[5])
