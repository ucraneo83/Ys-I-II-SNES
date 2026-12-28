#!/usr/bin/env python3
"""show.py LOGIC.asm BANK:FROM-TO   translated code in short form, one line per label, calls with names"""
import re, sys
b, r = sys.argv[2].split(':'); lo, hi = (int(x, 16) for x in r.split('-')); out, on, cur = [], False, None
for l in open(sys.argv[1]):
    l = l.rstrip()
    m = re.match(rf'L{b}_(\w{{4}}):', l)
    if m: a = int(m[1], 16); on = lo <= a <= hi; cur = [f'{a:04X}'] if on else None; out += [cur] if on else []; continue
    if re.match(r'[LF]\w+:', l): on = False
    if on and l.strip() and not l.strip().startswith(('.', ';')): cur.append(l.strip())
line = ''
for c in out:
    s = c[0] + ' ' + ' / '.join(c[1:]); s = s.replace(f'L{b}_', '_').replace('L80_', '80:').replace('F81_', '81:').replace('F82_', '82:').replace('F80_', '80:').replace('.b ', ' ').replace('.w ', ' ')
    if len(line) + len(s) > 190: print(line); line = ''
    line += s + ' | '
print(line)
