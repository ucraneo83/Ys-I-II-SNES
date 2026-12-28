#!/usr/bin/env python3
"""calm_check.py DIR   see calm.lua"""
import collections, sys
import numpy as np
D = sys.argv[1] + '/'; bad = 0
def say(n, ok, t):
    global bad; bad += not ok; print(f'{n}: {"right" if ok else "WRONG"}; {t}')
a, b = (open(D + f'ram_{m}.bin', 'rb').read() for m in (0, 1)); n = min(len(a), len(b)) // 0x1E00; A, B = (np.frombuffer(v[:n * 0x1E00], np.uint8).reshape(n, 0x1E00) for v in (a, b)); sh = min(range(-6, 7), key=lambda k: int((A[max(0, k):n + min(0, k)] != B[max(0, -k):n + min(0, -k)]).sum())); d = np.flatnonzero(A[max(0, sh):n + min(0, sh)] != B[max(0, -sh):n + min(0, -sh)]); print(f"one of the two runs is {abs(sh)} pictures ahead") if sh else None; n -= abs(sh); say('the game itself', len(d) == 0 and n >= 590, f'{n} pictures, {len(d)} bytes of the logic differ' + (f', first in picture {d[0] // 0x1E00} at ${0x2200 + d[0] % 0x1E00:04X}' if len(d) else ''))
R = {}
for m in (0, 1):
    P = collections.defaultdict(list)
    for l in open(D + f'steps_{m}.txt'): f, x, w, s, c = map(int, l.split()); P[x, c].append((f, w, s))
    want = shown = 0; other = 0; wrong = 0; every = collections.Counter()
    for (x, c), q in P.items():
        last = None
        for (f0, w0, s0), (f1, w1, s1) in zip(q, q[1:]):
            if f1 - f0 != 1: last = None; continue
            if c != 4 or w1 >= 0x40 or w0 >= 0x40: other += s1 != w1; continue
            wrong += (s1 ^ w1) & 0xFC != 0
            if w0 >> 2 == w1 >> 2: want += w0 != w1; shown += s0 != s1; wrong += s0 != s1 and s0 >> 2 != s1 >> 2
            if s0 != s1:
                if s0 & 0xFC == s1 & 0xFC and last is not None: every[f1 - last] += 1          # (turning round is no step)
                last = f1 if s0 & 0xFC == s1 & 0xFC else None
    R[m] = want, shown, other, wrong, every
say('off', R[0][0] == R[0][1] > 100 and not R[0][2] + R[0][3], f'{R[0][1]} steps shown, {R[0][0]} wanted; usually every {[k for k, v in R[0][4].most_common(3) if v]} pictures')
fast = sum(v for k, v in R[1][4].items() if k < 8); say("on", R[1][1] > 40 and not fast and not R[1][2] + R[1][3], f'{R[1][1]} steps shown, {R[1][0]} wanted; usually every {[k for k, v in R[1][4].most_common(3) if v]} pictures; other figures changed {R[1][2]}, wrong pictures {R[1][3]}')
L = open(D + 'menu.txt').read().split('\n'); ok = len(L) > 6 and 'first 320: line 2, calm 0' in L[1] and 'first 370: line 2, calm 1, battery 5A 01 FE' in L[2] and 'second 240: line 0, calm 1, battery 5A 01 FE' in L[3]; say('menu', ok, ' | '.join(L[1:4])); sys.exit(bad > 0)
