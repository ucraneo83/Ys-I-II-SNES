#!/usr/bin/env python3
"""calm2_show.py DIR [SHEET.png]   see calm2.lua: per figure how often its picture changes, as wanted and as shown; the time between two changes; steps shown that are out of order; and pictures shown that the logic never asked for"""
import collections, glob, sys, numpy as np
D = sys.argv[1]; P = collections.defaultdict(list)
for l in open(D + '/calm2.txt'): q = l.split(); P[int(q[1]), int(q[2])].append((int(q[0]), int(q[3], 16), int(q[4], 16), int(q[5]), int(q[6])))
for k, q in sorted(P.items()):
    w = [b[1] != a[1] for a, b in zip(q, q[1:])]; s = [b[2] != a[2] for a, b in zip(q, q[1:])]; t = [b[0] for a, b in zip(q, q[1:]) if a[2] != b[2]]; gap = collections.Counter(np.diff(t).tolist()); odd = {a[2] for a in q} - {a[1] for a in q}; still = sum(b[2] != a[2] and b[3:] == a[3:] for a, b in zip(q, q[1:]))
    if sum(w) < 4: continue
    back = sum(a[2] >> 2 == b[2] >> 2 and (b[2] - a[2]) & 3 not in (0, 1) for a, b in zip(q, q[1:])); print(f'figure {k[0]} class {k[1]}: pictures {q[0][0]}-{q[-1][0]}, wanted {sum(w) * 60 / len(q):.1f} a second, shown {sum(s) * 60 / len(q):.1f}; {still} changes standing still; out of order {back}; between changes {dict(gap.most_common(5))}; asked for {" ".join("%02X" % v for v in sorted({a[1] for a in q}))[:80]}' + (f'; never asked for {" ".join("%02X" % v for v in sorted(odd))}' if odd else ''))
if len(sys.argv) > 2:
    from PIL import Image, ImageDraw
    F = sorted(glob.glob(D + '/s*.png'))[:35]; I = [Image.open(f).convert('RGB').resize((256, 224), 0) for f in F]; S = Image.new('RGB', (1792, 224 * -(-len(F) // 7))); d = ImageDraw.Draw(S)
    for i, im in enumerate(I): S.paste(im, (i % 7 * 256, i // 7 * 224)); d.text((i % 7 * 256 + 2, i // 7 * 224 + 2), F[i][-9:-4], fill=(255, 255, 0))
    S.save(sys.argv[2])
