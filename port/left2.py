"""left2.py NAME ...   what is left of a logic comparison of Ys II without the scratch cells that differ in Ys I's good comparisons too"""
import os, sys
T = os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/test/'); NOISE = [(0x2020, 0x2024), (0x2070, 0x2070), (0x2080, 0x2093), (0x20E7, 0x20EF), (0x2F38, 0x2F77), (0x2C3E, 0x2C3E)]
for n in sys.argv[1:]:
    d = T + (f'dots_{n}/' if os.getenv('DOTS') else f'lock_{n}_0/')
    if not os.path.exists(d + 'result.txt'): print(n, 'no result'); continue
    r = open(d + 'result.txt').read().split('\n'); L = [l.split() for l in open(d + 'diffs.txt')]; c = {}
    for p, a, w, g in L:
        x = int(a, 16)
        if not any(lo <= x <= hi for lo, hi in NOISE): c.setdefault(x, []).append((int(p), w, g))
    fr = open(d + 'frames.txt').read().split(); ps = sorted({p for v in c.values() for p, _, _ in v})
    print(f'{n}: {r[0] if "done" in r[0] else " ".join(r[:3])[:150]}; left: {sum(map(len, c.values()))} at {len(c)} addresses in {len(ps)} passes', '' if not ps else f'(first {ps[0]})')
    for x, v in sorted(c.items(), key=lambda t: t[1][0][0])[:int(os.getenv('N', '10'))]: print(f'   {x:04X} pass {v[0][0]}: want {v[0][1]} got {v[0][2]}, {len(v)} times')
