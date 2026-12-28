#!/usr/bin/env python3
"""where.py PROG.sym BANK:ADDR...   which label of the ROM is this? (common code is the same in every bank)"""
import re, sys
s = sorted((int(m[1] + m[2], 16), m[3]) for l in open(sys.argv[1]) if (m := re.match(r'(\w\w):(\w{4}) (\S+)$', l.strip())) and not m[3].startswith('_'))
for q in sys.argv[2:]:
    b, a = q.split(':'); k = int(b + a, 16)
    if k & 0xFFFF < next(v & 0xFFFF for v, n in s if n == "RunLogic") + 8 and int(b, 16) >= 0xA0 and int(b, 16) & 7 in (1, 2, 3, 6): k = 0xA10000 | k & 0xFFFF
    if 0x80 <= k >> 16 < 0xA0: k &= 0x7FFFFF
    c = [x for x in s if x[0] <= k] or [(0, '?')]; print(q, '=', c[-1][1], '+%d' % (k - c[-1][0]))
