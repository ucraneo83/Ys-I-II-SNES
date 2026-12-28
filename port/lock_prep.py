#!/usr/bin/env python3
"""Prepare a recorded stretch (run_loop.sh) for the logic test: lock_prep.py LOOP.bin BUILD_DIR OUT_DIR [FIRST_PASS [PASSES]]
OUT_DIR/start.bin: bank $7E as the logic wants it; exp.bin: the expected 8 KB per pass; info.txt: addresses for lock.lua.
Differences between the two worlds are taken out here: addresses of tasks are ours, page-4 pointers are flat."""
import json, os, re, sys
L, B, O = sys.argv[1:4]; first = int(sys.argv[4]) if len(sys.argv) > 4 else 0; count = int(sys.argv[5]) if len(sys.argv) > 5 else 1 << 30
os.makedirs(O, exist_ok=True); d = open(L, 'rb').read(); cd = d[:65536]; n = (len(d) - 65536) // 8196; J = json.load(open(B + '/logic.json'))
rec = lambda i: (int.from_bytes(d[65536 + i * 8196:65540 + i * 8196], 'little'), bytearray(d[65540 + i * 8196:65536 + (i + 1) * 8196]))
sym = {}
for l in open(B + '/prog.sym'):
    m = re.match(r'([0-9a-fA-F]+):([0-9a-fA-F]+) (\S+)', l)
    if m: sym[m[3]] = int(m[1], 16) << 16 | int(m[2], 16)
known = {}; unknown = {}
for a, b, l in J['tasks']: known[a, b] = sym[l] & 0xFFFF
HOUSE = (lambda s: 48 <= s < 56) if os.environ.get("YS_BOOK") == "2" else (lambda s: s >= 64)          # houses belong to the stretch
AREA = rec(first)[1][0xE49]
LIGHT = {(0x38, 0x7AC7), (0x42, 0x7B1A), (0x48, 0x73C3)} if os.environ.get('YS_BOOK') == '2' else set()          # the original's own light in rooms he cannot see: ours is another one (unseen.asm)
def has(a, b): return b == 0x86 and (AREA, a) in LIGHT or (a, 0) in known or (a, b) in known or (f'L80_{a:04X}' if a < 0x6000 else f'LA{AREA:02X}_{a:04X}' if b == 0x86 else f'L{b:02X}_{a:04X}') in sym
def ours(a, b):
    if (a, 0) in known: return known[a, 0]
    if (a, b) in known: return known[a, b]
    l = f'L80_{a:04X}' if a < 0x6000 else f'LA{AREA:02X}_{a:04X}' if b == 0x86 else f'L{b:02X}_{a:04X}'
    if l in sym: return sym[l] & 0xFFFF
    unknown[f'{b:02X}:{a:04X}'] = unknown.get(f'{b:02X}:{a:04X}', 0) + 1; return known[0x42D7, 0]
PTR = [(0x50, 0xC51), (0x52, 0xC52), (0xC55, 0xC57), (0xC4D, 0xC53)]          # pointer, its bank
def convert(r):
    for x in range(0x30):
        at = (0x6A6 if x % 2 == 0 else 0x6D5) + x; a = r[at] | r[at + 1] << 8
        if r[0x706 + x] in (0x81, 0x82, 0x86) and (r[0x676 + x] or has(a, r[0x706 + x])): v = ours(a, r[0x706 + x]); r[at], r[at + 1] = v & 255, v >> 8      # (ended tasks leave their address behind)
    for p, b in PTR:
        if 0x80 <= r[p + 1] < 0xC0 and 0x83 <= r[b] <= 0x86: r[p + 1] = r[p + 1] + (r[b] - 0x83) * 0x20 & 255
    return bytes(r)
if 'YS_CLEAN' in os.environ:                                    # the longest part of one scene without tasks we do not have
    def ok(r): return all(not r[0x676 + x] or has(r[at] | r[at + 1] << 8, r[0x706 + x]) or r[0x706 + x] == 0x81 and r[at] | r[at + 1] << 8 == 0x6B21 for x in range(0x30) for at in [(0x6A6 if x % 2 == 0 else 0x6D5) + x])
    runs, s0, sc = [], None, None
    for i in range(n):
        r = rec(i)[1]; good = ok(r)
        if s0 is not None and (not good or r[0x6D] != sc and not HOUSE(r[0x6D])): runs.append((i - s0, s0)); s0 = None
        if good and s0 is None and r[0x3E] == 0 and not HOUSE(r[0x6D]): s0, sc = i, r[0x6D]       # (houses, 64 on, belong to the stretch; a window that is open already could not be redrawn)
    if s0 is not None: runs.append((n - s0, s0))
    count, first = max(runs); count -= 1; print('clean part: passes', first, 'to', first + count, end='; '); AREA = rec(first)[1][0xE49]
last = min(n - 1, first + count); scene = rec(first)[1][0x6D]; exp = bytearray(); frames = []
for i in range(first, last + 1):
    f, r = rec(i)
    if r[0x6D] != scene and not HOUSE(r[0x6D]): break
    exp += convert(r); frames.append(f)
img = bytearray(65536); r0 = exp[:8192]; img[0:0x100] = r0[:0x100]; img[0x2200:0x4000] = r0[0x200:]
img[0x4000:0x8000] = cd[:0x4000]; img[0x8000:] = cd[0x6000:0xE000]
for a, c in J['cells82'].items(): img[c] = cd[0x4000 + (int(a, 16) & 0x1FFF)]
open(O + '/start.bin', 'wb').write(img); open(O + '/exp.bin', 'wb').write(exp)
# Adol's pictures for what he carries at that moment (the program loads him for a new game): lines of the block table
look = (exp[0xC71] < 0x80) + 2 * (exp[0xC72] < 0x80); d2 = open(B + '/data2.bin', 'rb').read(); ar = open(B + '/data2.bin.areas', 'rb').read(); w2 = lambda a: d2[a] | d2[a + 1] << 8; u = lambda a: cd[0x6000 + a] | cd[0x6001 + a] << 8
desc = u(u(4) + look * 2); q = next(w2(f * 4 + 2) - 0x8000 for f in range(96) if d2[f * 4] and sum(x != y for x, y in zip(ar[(d2[f * 4] - 1) * 0x8000:][:0x2000], cd[0x6000:0x8000])) < 64)          # (a program may have changed a few bytes)
top = q; used = {0}                           # the classes that somebody in the list has: a beaten boss's entry stays behind while other pictures lie in his place
for p in range(0, len(frames), 8):
    x = 0x40
    for _ in range(64):
        x = exp[p * 8192 + 0xE74 + x]
        if x >= 0x40: break
        used.add(exp[p * 8192 + 0xF38 + x] & 7)
with open(O + '/blocks.txt', 'w') as f:
    for cl in sorted(used):                         # and the set of the scene: every class of sprites whose table of pictures is that of a set
        table = exp[0xE5C + cl] | exp[0xE64 + cl] << 8; q = top
        while w2(q) != 0xFFFF and not (w2(q + 2) == desc if cl == 0 else w2(q + 2) and table and u(w2(q + 2)) == table): q += 10
        if w2(q) == 0xFFFF: continue
        hi = (exp[0xE4C + cl] | exp[0xE54 + cl] << 8) >> 3; at, bk = w2(q + 6), d2[q + 8]
        for k in range((w2(q + 4) + 255) >> 8):
            f.write(f'{hi + k} {at} {bk}\n'); at += 512
            if at > 0xFFFF: at, bk = 0x8000, bk + 1
g = lambda k: sym[k]
with open(O + '/info.txt', 'w') as f:
    for k in ('RunLogic', 'LockLoop', 'LockDone', 'PassDone'): f.write(f'{k} {g(k) & 0xFFFF | (0xA1 if k == "RunLogic" else 0x80) << 16}\n')
    f.write(f'passes {len(frames)}\nscene {scene}\n')
open(O + '/frames.txt', 'w').write('\n'.join(map(str, frames)))
print(len(frames), 'passes from frame', frames[0], 'to', frames[-1], 'scene', scene, 'tasks not translated:', unknown)
