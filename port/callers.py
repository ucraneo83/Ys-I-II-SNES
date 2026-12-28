#!/usr/bin/env python3
"""callers.py LOGIC.asm A14 67B7 [DEPTH]   who gets to this place? Upwards through the translated code: calls, jumps, tables and tasks started by address"""
import re, sys
f, area, at = sys.argv[1], sys.argv[2], int(sys.argv[3], 16); depth = int(sys.argv[4]) if len(sys.argv) > 4 else 12
L = open(f).read().split('\n'); pre = 'L' + area + '_'; lab = {}; order = []
for i, l in enumerate(L):
    m = re.match(pre + r'(\w{4}):', l)
    if m: order.append((int(m[1], 16), i)); lab[int(m[1], 16)] = i
lines = sorted(i for _, i in order); addr = {i: a for a, i in order}
from bisect import bisect_right
def place(i):                      # the label before line i
    k = bisect_right(lines, i) - 1; return addr[lines[k]] if k >= 0 else None
ref = {}                           # target -> places that name it
for i, l in enumerate(L):
    for m in re.finditer(pre + r'(\w{4})\b', l):
        if not l.startswith(m[0]) and place(i) is not None and i <= lines[-1] + 400: ref.setdefault(int(m[1], 16), []).append((place(i), l.split()[0]))
starts = {}                        # lda #lo / sta $20 / lda #hi / sta $21
T = [(i, l.strip()) for i, l in enumerate(L) if lines and lines[0] <= i <= lines[-1] + 400 and l.strip() and not l.rstrip().endswith(':')]
for k in range(len(T) - 6):
    s = ' ; '.join(t for _, t in T[k:k + 6]); m = re.match(r'lda\.b #\$?(\w+) ; sta\.b \$20 ; lda\.b #\$?(\w+) ; sta\.b \$21', s)
    if m: starts.setdefault(int(m[2], 16) << 8 | int(m[1], 16), []).append((place(T[k][0]), 'TASK'))
for k in range(len(T) - 3):       # ldx #hi ; ldy #lo ; jsr 80:57E2 (or another starter)
    m = re.match(r'ldx\.b #\$?(\w+) ; ldy\.b #\$?(\w+) ; js[rl] ', ' ; '.join(t for _, t in T[k:k + 3]))
    if m: starts.setdefault(int(m[1], 16) << 8 | int(m[2], 16), []).append((place(T[k][0]), 'TASK'))
def flow(a):                       # the labels that run on into this one
    k = lines.index(lab[a]); out = []
    while k > 0:
        j = lines[k] - 1
        while j > 0 and not L[j].strip(): j -= 1
        if re.match(r'\s*(rts|rtl|jmp|bra|brl|\.dw)\b', L[j]) and not re.match(r'\s*jmp\.w _', L[j]): break
        k -= 1; out.append(addr[lines[k]])
    return out
seen = set(); todo = [(at if at in lab else max(a for a in lab if a <= at), 0, '')]
while todo:
    a, d, how = todo.pop(0)
    if a in seen or d > depth: continue
    seen.add(a); up = [(b, 'runs on') for b in flow(a)[-1:]] + ref.get(a, []) + starts.get(a, [])
    print('  ' * d + f'{a:04X} {how}' + ('' if up else '   <- nobody in the code (an event or the scene starts it)'))
    todo = [(b, d + 1, w) for b, w in up if b != a] + todo
