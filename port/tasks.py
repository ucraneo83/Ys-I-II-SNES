#!/usr/bin/env python3
"""tasks.py LOOP.bin OUT_DIR PROG.sym [PASS]   the tasks of a recorded state: the original's address, and ours in the test"""
import re, sys
d = open(sys.argv[1], 'rb').read(); e = open(sys.argv[2] + '/exp.bin', 'rb').read(); p = int(sys.argv[4]) if len(sys.argv) > 4 else 0
s = sorted((int(m[1] + m[2], 16), m[3]) for l in open(sys.argv[3]) if (m := re.match(r'(\w\w):(\w{4}) ([LF]\w+)$', l.strip()))); r = d[65540 + p * 8196:][:8192]; q = e[p * 8192:][:8192]; x = 0
while x != 0xFF:
    at = (0x6A6 if x % 2 == 0 else 0x6D5) + x; o = r[at] | r[at + 1] << 8; n = q[at] | q[at + 1] << 8; b = r[0x706 + x]; w = [k for a, k in s if a & 0xFFFF == n and (a >> 16) & 7 == (1 if n < 0x9000 else b & 7)]
    print(f'{x:02X} {b:02X}:{o:04X} -> {n:04X} {w[:2]} state {r[0x826 + x]:02X} wait {r[0x766 + x]:02X}'); x = r[0x616 + x]
