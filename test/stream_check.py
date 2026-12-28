#!/usr/bin/env python3
"""stream_check.py DIR   the log and the pictures of the store (stream.lua) against stream.bin: whole chunks in the right order, the store never dry, always something to hear"""
import glob, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from store import *
D = sys.argv[1]; cur = None; bad = 0; P = {}
for l in open(D + '/stream_log.txt'):
    if l.startswith('piece'): cur = int(l[6:]); P[cur] = []
    else: q = l.split(); P[cur].append({q[k]: q[k + 1] for k in range(1, len(q) - 1, 2)})
for n, r in P.items():
    _, first, loop, total, div = T[n]; div &= 127; R = slots(n); W = shape(n)[0]
    a = next((i for i, q in enumerate(r) if q['son'] == '1'), 0); st = next((i for i, q in enumerate(r) if i >= a and q['son'] == '2'), None); play = r[st:] if st is not None else []; dry = sum(q['son'] != '2' for q in play); low = min((int(q['fill']) for q in play), default=0); heard = sum(q['out'] != '00' for q in play); env = sum(q['env'] == '7F' for q in play); wrong = chunks = 0
    for f in glob.glob(D + f'/ring_{n}_*.bin'):
        t = int(re.search(r'_(\d+)\.bin', f)[1]); sent = int(r[t]['swb']); m = open(f, 'rb').read(); hit = []
        for w in range(W): hit.append(R.get(read(m, w, n)))
        have = [w for w in range(W) if hit[w]]; chunks += len(have); newest = [hit[(sent - 1 - k) % W] for k in range(1, 12)]          # the last ones that came, backwards
        if any(h is None for h in newest) or not all(any(b == a - 1 or loop >= 0 and a == loop - first and b == total - 1 for a in A for b in B) for A, B in zip(newest, newest[1:])): wrong += 1
    ok = st is not None and st < 30 and not dry and low > 60 and not wrong and env >= len(play) - 2; bad += not ok; print(f'piece {n}: {"right" if ok else "WRONG"}; begins after {st} pictures, store at least {low} blocks ({low * div / 8000:.2f} s), dry {dry}, heard in {heard} of {len(play)} pictures, sent again {r[-1]["lost"]}, {wrong} pictures of the store wrong')
sys.exit(bad > 0)
