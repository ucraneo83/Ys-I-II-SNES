#!/usr/bin/env python3
"""dots_check.py OUT_DIR ORIGINAL_PICTURES SHEET.png   compares the shared part of the field (see run_dots.sh)"""
import glob, os, sys, numpy as np
from PIL import Image
HOUSE = (lambda s: 48 <= s < 56) if os.environ.get("YS_BOOK") == "2" else (lambda s: s >= 64)
O, L, sheet = sys.argv[1:4]; exp = open(O + '/exp.bin', 'rb').read(); frames = [int(x) for x in open(O + '/frames.txt')]
cams = {}; house = {}
for l in open(O + '/cams.txt'): p, *q = map(int, l.split()); cams[p] = q[:2]; house[p] = q[2]
R = lambda p, a: exp[p * 8192 + (a & 0x1FFF)]
TOP = 23                                         # first line of the field in our pictures (7 lines above the picture, 16 of border)
def ours(p): return (np.array(Image.open(f'{O}/p{p:05d}.png').convert('RGB'))[TOP:TOP + 128] >> 5).astype(int)
cache = {}
def orig(f):
    fn = f'{L}/q{f:06d}.ppm'
    if fn not in cache: cache[fn] = np.round(np.array(Image.open(fn).convert('RGB')) / 255 * 7).astype(int) if os.path.exists(fn) else None
    return cache[fn]
def diff(p, d):
    v = diff1(p, d, 0)
    if v is None or not v[0].any(): return v
    for k in (1, 2):                            # the original's split of the screen comes late now and then: its map one or two lines lower, the characters in their place (edges of characters: under 2 %)
        w = diff1(p, d, k)
        if w is not None and w[0].shape == v[0].shape and (v[0] & w[0])[:-k].mean() < 0.02 and v[0].mean() > 0.2: late.add(p); return v[0] & False, v[1], v[2]
    return v
late = set()
def diff1(p, d, k):
    o = orig(frames[p] + d)
    if o is None: return None
    s16 = lambda v: v - 65536 if v & 0x8000 else v; cx, cy = map(s16, cams[p]); px = s16(R(p, 0x63) | R(p, 0x64) << 8) * 8 + (R(p, 0x2C37) & 7); py = s16(R(p, 0x65) | R(p, 0x66) << 8) * 8 + (R(p, 0x2C39) & 7)
    a = ours(p); x0 = cx - px + 8; y0 = cy - py + 27 + k; l, r = max(0, 24 - x0), min(256, 312 - x0)        # its field: 288 dots from 24 on
    if y0 < 0 or r - l < 200: return None
    if house[p]: r = 120                  # a house: the portrait only, our text panel is another one
    b = o[y0:y0 + 128, x0 + l:x0 + r]; return (a[:b.shape[0], l:r] != b).any(-1), a[:, l:r], b
best = {}
for d in [int(x) for x in sys.argv[4].split(',')]:
    v = [(p, x[0].sum()) for p in cams if (x := diff(p, d)) is not None]; best[d] = v
    print(f'original {d} frames later: {len(v)} pictures, {sum(n == 0 for _, n in v)} equal, dots different on average {np.mean([n for _, n in v]) if v else 0:.1f}')
d = min(best, key=lambda k: np.mean([n for _, n in best[k]]) if best[k] else 1e9); bad = sorted(best[d], key=lambda t: -t[1])[:6]
if late: print(len(late), 'of the equal ones: the original shows its map a line or two lower')
print('best offset', d, 'worst', bad)
rows = []
for p, n in bad:
    if not n: continue
    m, a, b = diff(p, d); w = 262; e = np.where(m[..., None], [7, 0, 7], a // 3); rows.append(np.hstack([np.pad(x, ((0, 130 - x.shape[0]), (0, w - x.shape[1]), (0, 0))) for x in (a, b, e)]))
if rows: Image.fromarray((np.vstack(rows) * 36).astype(np.uint8)).save(sheet)
# masks in a house: the summary leaves out these flags (off the screen they may differ in the field), here they all count
if any(HOUSE(exp[p * 8192 + 0x6D]) for p in range(len(frames))):
    hm = [l for l in open(O + '/diffs.txt') if 0x2F38 <= int(l.split()[1], 16) <= 0x2F77 and HOUSE(R(int(l.split()[0]), 0x6D)) and R(int(l.split()[0]), 0x3E) >= 1]; print(f'house masks: {len(hm)} flags differ')
sc = [l for l in open(O + '/diffs.txt') if l.split()[1] == '206D']
if sc: print(f'house masks: 0 flags differ, but {len(sc)} scene changes did not come by themselves:', '; '.join(f'pass {q[0]} wants {int(q[2], 16)}' for q in map(str.split, sc)))
if os.getenv('YS_ALL'):          # which pictures of the figures are on screen when dots differ: entry's pattern -> seen in equal pictures, in others
    good, badp = {}, {}
    for p, n in best[d]:
        x = 0x40; seen = set()
        for _ in range(64):
            x = R(p, 0x2E74 + x)
            if x >= 0x40: break
            seen.add((R(p, 0x2F38 + x) & 7, R(p, 0x2EB8 + x), R(p, 0x2EF8 + x)))
        for s in seen: (badp if n else good)[s] = (badp if n else good).get(s, 0) + 1
    print('pictures only in unequal ones (class, attribute, pattern: how often):', ' '.join(f'{c}/{a:02X}/{q:02X}:{n}' for (c, a, q), n in sorted(badp.items()) if (c, a, q) not in good))
if len(best) > 1:                # a pass of the original may take one picture longer: each picture at the moment that fits better
    m = {}
    for dd, v in best.items():
        for p, n in v: k = frames[p] + dd; m[k] = min(n, m.get(k, 1 << 30))
    b = sorted(m.items(), key=lambda t: -t[1]); print(f'pictures of the original that one of ours is equal to, at either moment: {sum(n == 0 for n in m.values())} of {len(m)} equal; the others', ' '.join(f'{p}:{n}' for p, n in b[:14] if n))
