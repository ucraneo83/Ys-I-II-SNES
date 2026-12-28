#!/usr/bin/env python3
"""calm2_check.py DIR [MIN]   see calm2.lua: with CALM on nobody's legs change more often than every 8 pictures while he goes one way, gestures and people who stand are shown as they are, and no picture that the logic never asked for. MIN = people who have to be in it"""
import collections, sys
P = collections.defaultdict(list); bad = n = 0
for l in open(sys.argv[1] + '/calm2.txt'): q = l.split(); P[int(q[1]), int(q[2])].append((int(q[0]), int(q[3], 16), int(q[4], 16)))
for k, q in sorted(P.items()):
    if k[1] != 4 or sum(a[1] != b[1] for a, b in zip(q, q[1:])) < 4 or all(a[1] == a[2] for a in q): continue          # (things that move are left alone)
    n += 1; last = None; quick = still = 0; since = q[0][0]; ok = {a[1] for a in q}; ok |= {v & 0xF0 | w for v in ok if any({v & 0xF0 | g + s for s in range(4)} <= ok for g in (0, 4, 8, 12)) for w in range(16) if v >> 2 == (v & 0xF0 | w) >> 2}; odd = sum(a[2] not in ok for a in q)
    for a, b in zip(q, q[1:]):
        if b[0] - a[0] > 1: last = None; since = b[0]; continue
        if a[1] != b[1]: slow = b[0] - since >= 8; since = b[0]
        if a[2] != b[2]:
            if a[2] >> 2 == b[2] >> 2 and last is not None and b[0] - last < 8: quick += 1
            last = b[0] if a[2] >> 2 == b[2] >> 2 else last          # (turning round is no step)
        if b[0] - since >= 17 and b[1] != b[2]: still += 1
    bad += bool(quick or still or odd); print(f'figure {k[0]}: {len(q)} pictures; {quick} steps too quick, {still} pictures of somebody standing wrong, {odd} pictures never asked for')
print(f'calm steps: {n} people, {"right" if not bad and n >= int((sys.argv[2:] or [1])[0]) else "WRONG"}'); sys.exit(bad > 0 or n < int((sys.argv[2:] or [1])[0]))
