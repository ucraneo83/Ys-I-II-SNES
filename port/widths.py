#!/usr/bin/env python3
"""widths.py DISC ANALYSIS.pickle   how wide are the lines of the house texts (18 letters, wrapped as in the original) with proportional letters?"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from texts import *; sys.argv = sys.argv[:3]
c = area_file(disc, 9); z = Lz(c, 0); F = bytes(z.next() for _ in range(1536)); W = {}
for g in range(96):
    m = 0
    for b in F[g * 16:g * 16 + 16]: m |= b
    L = next((k for k in range(8) if m >> (7 - k) & 1), 0); R = next((7 - k for k in range(8) if m >> k & 1), -1); W[g] = (L, R - L + 1 if m else 0)
print('letters', ' '.join(f'{chr(g + 32) if g + 32 < 127 else "?"}{W[g][1]}' for g in range(96)))
def lines(s):
    out, cur, i = [], [], 0
    while i < len(s):
        x = s[i]; i += 1
        if x == 0x16: i += 4; continue
        if x == 0x24: out.append(cur); cur = []; continue
        if x in (0x0C, 0x14): out.append(cur); cur = []; continue
        if x < 0x20: continue
        if x < 0x60: g = None if x != 0x20 else 0
        elif x < 0x80: g = x - 0x20
        else: g = x - 0xA0
        if x == 0x5C: cur += [ord('0') - 32] * 4; continue                 # a price
        if x == 0x21: g = 0
        cur.append(g if g is not None else 0)
        if len(cur) == 18: out.append(cur); cur = []
    return out + [cur]
def px(l, gap, space): return sum((W[g][1] + gap) if W[g][1] else space for g in l)
def text(l): return ''.join(chr(g + 32) for g in l)
A = {}; T = scene_table(disc)
for f, r in ((0x0C, range(0, 62)), (0x0E, range(0, 49)), (0x1E, range(0, 11))):
    A[f] = [(k, l) for k, s in enumerate(strings(Area(disc, f))) if k in r and 0x16 not in s for l in lines(s)]
for gap, space in ((1, 4), (1, 5), (1, 6)):
    v = sorted(((px(l, gap, space) - 1, f, k, text(l)) for f in A for k, l in A[f] if l), reverse=True); print(f"gap {gap}, space {space}: over 128:", sum(x[0] > 128 for x in v), "of", len(v), [x for x in v if x[0] > 128][:14], "widest", v[0][0])
# a space of S dots, or 4 if the line is already far along: pen > LIM(column)
def adaptive(l, wide, a8):                          # a8: average dots per column still to come, in eighths
    x = narrow = n = 0
    for c, g in enumerate(l):
        if W[g][1]: x += W[g][1] + 1; continue
        n += 1; lim = 128 - wide - ((17 - c) * a8 >> 3); w = wide if x <= lim else 4; narrow += w == 4; x += w
    return x - 1, narrow, n
L = [l for f in A for k, l in A[f] if l]
for wide in (6, 5):
    for a8 in range(44, 65, 2):
        r = [adaptive(l, wide, a8) for l in L]; print(f'space {wide} or 4, {a8}/8 per column: over 128: {sum(x[0] > 128 for x in r)}, widest {max(x[0] for x in r)}, narrow spaces {sum(x[1] for x in r)} of {sum(x[2] for x in r)}')
print('graded: the widest of 6, 5, 4 that leaves room')
from collections import Counter
def graded(l, a16, ws=(6, 5, 4)):
    x = 0; used = Counter()
    for c, g in enumerate(l):
        if W[g][1]: x += W[g][1] + 1; continue
        w = next((w for w in ws if x + w + ((17 - c) * a16 >> 4) <= 128), ws[-1]); used[w] += 1; x += w
    return x - 1, used
for a16 in range(108, 126, 2):
    r = [graded(l, a16) for l in L]; print(f'{a16}/16: over 128: {sum(x[0] > 128 for x in r)}, widest {max(x[0] for x in r)}, spaces', dict(sum((x[1] for x in r), Counter())))
