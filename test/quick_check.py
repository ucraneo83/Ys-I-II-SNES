#!/usr/bin/env python3
"""quick_check.py BOOK BUILD play.txt   what L and R did (run_quick.sh) against the inventory's own table and the things he owns"""
import re, sys
book, build, log = int(sys.argv[1]), sys.argv[2], open(sys.argv[3]).read()
rom = open(build + '/ys-snes.sfc', 'rb').read()
for l in open(build + '/prog.sym'):
    m = re.match(r'(\w\w):(\w{4}) IMG82$', l)
    if m: at = (int(m[1], 16) & 0x7f) * 0x8000 + int(m[2], 16) - 0x8000
table = [rom[at + (0x535 if book == 2 else 0x529) + 3 * k] for k in range(40 if book == 2 else 30)]
ev = []
for l in log.split('\n'):
    m = re.search(r'\| done:? ?(.*)$', l); t = l.split('|')[-1].strip()
    if (m := re.search(r'\b(2[0-9A-F]{3}) = ([0-9A-F]{2})', t)): ev.append((m[1], int(m[2], 16)))
    elif (m := re.search(r'press (r|l|b|select)$', t)): ev.append(('key', m[1]))
flags = {int(a, 16): v for a, v in ev[:8]}; assert len(flags) == 8, 'the run did not get this far'
has = lambda i: flags.get(0x2ABF + (i >> 3), 0) & 0x80 >> (i & 7) != 0
own = [(k, table[k]) for k in range(len(table)) if has(table[k])]; spells = [v for v in range(6) if has(18 + v)] if book == 2 else []
states, keys, cur = [], [], []
for a, v in ev[8:]:
    if a == 'key': keys.append(v)
    else:
        cur.append(v)
        if len(cur) == 3: states.append((tuple(keys), tuple(cur))); keys, cur = [], []
def step(s, k, window):
    p, i, m = s
    if window: return s
    if k == 'l' and book == 2:
        return (p, i, next(x for x in [*range(m + 1 if m < 6 else 0, 6), *range(6)] if x in spells)) if spells else s
    if k in 'rl' and own:
        o = [x for x, _ in own]; n = next((x for x in o if x > p), o[0]) if k == 'r' and p < 255 else o[0] if k == 'r' else next((x for x in o[::-1] if x < p), o[-1])
        return n, table[n], m
    return s
s = states[0][1]; wrong = changes = 0; window = False
for keys, now in states[1:]:
    e = s
    for k in keys:
        if k == 'select': window = True
        elif k == 'b': window = False
        else: e = step(e, k, window)
    if e != now: wrong += 1; print(f'  after {" ".join(keys) or "waiting"}: place, thing, ring or magic {["%02X" % x for x in now]}, expected {["%02X" % x for x in e]}')
    changes += now != s; s = now
print(f'quick switch, book {book}: he owns {len(own)} things' + (f' and {len(spells)} spells' if book == 2 else '') + f'; {len(states) - 1} looks, {changes} changes, {wrong} wrong' + ('' if changes > 5 and not wrong and len(states) > 20 else '  WRONG'))
