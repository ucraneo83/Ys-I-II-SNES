#!/usr/bin/env python3
"""stack.py PROG.sym BYTE...   which calls of the translated logic are on this stack?"""
import re, sys
s = sorted((int(m[1] + m[2], 16), m[3]) for l in open(sys.argv[1]) if (m := re.match(r'(\w\w):(\w{4}) ([LF]\w+)$', l.strip()))); b = [int(x, 16) for x in sys.argv[2:]]
for k in range(len(b) - 1):
    a = b[k] | b[k + 1] << 8
    for bank in (0xA1, 0xA2, 0xA3, 0xA6, 0xAE):
        c = [x for x in s if x[0] <= (bank << 16 | a) and x[0] >> 16 == bank]
        if a >= 0x8000 and c and (bank << 16 | a) - c[-1][0] in (2, 3, 5, 6): print(f'+{k}: {a:04X} {c[-1][1]} +{(bank << 16 | a) - c[-1][0]}', end='  ')
print()
