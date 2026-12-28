#!/usr/bin/env python3
"""stream2_check.py DIR   the special cases of stream2.lua"""
import glob, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from store import *
D = sys.argv[1]; C = {}; cur = None
for l in open(D + '/cases.txt'):
    if l.startswith('case'): cur = l[5:].strip(); C[cur] = []
    else: q = l.split(); C[cur].append({q[k]: int(q[k + 1], 16 if q[k] in ('env', 'out', 'pitch') else 10) for k in range(1, len(q) - 1, 2)})
def store(n, case, t):          # numbers of the chunks in the store, newest first
    R = slots(n); m = open(D + f'/store_{case}_{t}.bin', 'rb').read(); w0 = C[case][t]['swb']; out = []
    for k in range(1, shape(n)[0] - 3): out.append(R.get(read(m, w0 - 1 - k, n)))
    return out
def runs(h, n):                 # how many of the newest follow one another as they should (the loop included)
    _, first, loop, total, _ = T[n]; c = 0
    for A, B in zip(h, h[1:]):
        if A is None or B is None or not any(b == a - 1 or loop >= 0 and a == loop - first and b == total - 1 for a in A for b in B): break
        c += 1
    return c
bad = 0
def say(name, ok, text):
    global bad; bad += not ok; print(f'{name}: {"right" if ok else "WRONG"}; {text}')
if 'loop' in C:
    r = C['loop']; h = store(4, 'loop', 199); first, loop, total = T[4][1:4]; seam = any(A and B and loop - first in A and total - 1 in B for t in (99, 199) for q in [store(4, 'loop', t)] for A, B in zip(q, q[1:])); say('loop', seam and runs(h, 4) > 60 and all(q['son'] == 2 and q['env'] == 0x7F for q in r[60:]), f'the end is followed by the beginning of the loop: {seam}, {runs(h, 4)} chunks in order, never silent: {all(q["son"] == 2 for q in r[60:])}')
if 'end' in C:
    r = C['end']; z = next((i for i, q in enumerate(r) if i > 60 and q['son'] == 1), None); say('end', z is not None and all(q['act'] == 0 for q in r[z:]) and all(q['env'] == 0 for q in r[z + 2:]) and r[z - 1]['cnt'] == 0, f'silent after {z} pictures, {r[-1]["cnt"]} chunks left')
if 'pause' in C:
    r = C['pause']; a, e = r[155]['fill'], r[248]['fill']; h = store(30, 'pause', 399); say('pause', all(q['env'] == 0 or q['pitch'] == 0 for q in r[153:249]) and e >= a and r[258]['env'] == 0x7F and r[258]['pitch'] == 16384 // (T[30][4] & 127) and all(q['son'] == 2 for q in r[60:]) and runs(h, 30) > 40 and min(q['fill'] for q in r[60:]) > 60, f'stands still for {sum(q["pitch"] == 0 for q in r)} pictures, the store goes from {a} to {e} meanwhile, then on; {runs(h, 30)} chunks in order')
if 'fade' in C:
    r = C['fade']; z = next((i for i, q in enumerate(r) if i > 60 and q['vol'] == 0), 0) - 60; z2 = next((i for i, q in enumerate(r) if i > 330 and q['vol'] < 63), 0) - 320; say('fade', 140 <= z <= 160 and r[310]['vol'] == 124 and 170 <= z2 <= 195, f'silent after {z / 60:.2f} s (console 2.5), full again {r[310]["vol"]}, the slow one at half after {z2 / 60:.2f} s (console 3)')
if 'effects' in C:
    r = C['effects']; h = store(5, 'effects', 599); say('effects', all(q['son'] == 2 for q in r[30:]) and min(q['fill'] for q in r[30:]) > 60 and runs(h, 5) > 60, f'least store {min(q["fill"] for q in r[30:])} blocks, {(r[-1]["lost"] - r[0]["lost"]) & 255} chunks sent again, {runs(h, 5)} in order')
if 'change' in C:
    r = C['change']; h = store(6, 'change', 299); say('change', r[-1]['piece'] == 6 and runs(h, 6) > 60 and r[-1]['son'] == 2 and r[-1]['pitch'] == 16384 // (T[6][4] & 127), f'last piece plays, {runs(h, 6)} chunks in order')
sys.exit(bad > 0)
