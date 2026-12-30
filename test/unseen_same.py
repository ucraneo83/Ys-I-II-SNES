#!/usr/bin/env python3
"""unseen_same.py OLD_BUILD NEW_BUILD [MAPS]   Ys II, the rooms he cannot reach: the routines of two builds (folders with prog.sym, vars.txt, ys-snes.sfc) get the same random maps and ways, without an emulator.
Compared after every step: which cells are reached, the queue of changed cells, what the picture is said to show. Also: memory accesses of both (a measure of the time).
The interpreter w65.py is from FF5 Ultimate (~/ff5/test)."""
import os, random, re, sys
sys.path.insert(0, os.environ.get('W65', os.path.expanduser('~/ff5/test'))); from w65 import W65
class Cpu(W65):
    n = 0
    def rd(s, a):
        a &= 0xffffff; s.n += 1; b = a >> 16; o = a & 0xffff
        if b in (0x7e, 0x7f): return s.ram[a - 0x7e0000]
        if b & 0x40 == 0 and o < 0x2000: return s.ram[o]
        if o >= 0x8000: return s.rom[(b & 0x7f if b & 0x80 else b + 128) * 0x8000 + o - 0x8000]
        raise Exception('read %06x at %06x' % (a, s.at))
    def wr(s, a, v): s.n += 1; W65.wr(s, a, v)
class Build:
    def __init__(s, d):
        s.v = {k: int(v) for k, v in (l.split() for l in open(d + '/vars.txt'))}; s.y = {}
        for l in open(d + '/prog.sym'):
            m = re.match(r'(\w\w):(\w{4}) (\S+)$', l)
            if m: s.y.setdefault(m[3], int(m[2], 16))
        t = open(d + '/unseen.asm').read(); s.d = {k: int(re.search(r'\.DEFINE %s +\$(\w+)' % k, t)[1], 16) - 0x7e0000 for k in ('UREACH', 'USHOWN')}
        s.c = Cpu(open(d + '/ys-snes.sfc', 'rb').read()); s.t = {}
    def w(s, a, v): s.c.ram[a] = v & 255; s.c.ram[a + 1] = v >> 8 & 255
    def r(s, a): return s.c.ram[a] | s.c.ram[a + 1] << 8
    def call(s, name, game=False):
        s.c.n = 0
        if game: s.c.call(0x800000 | s.y[name], M=False, X=False, db=0x7e, dp=0, sp=0x1ef, far=True, limit=2000000)
        else: s.c.call(0x800000 | s.y[name], M=True, X=True, db=0x80, dp=0x1f00, sp=0x1ef, limit=2000000)
        t = s.t.setdefault(name, [0, 0, 0]); t[0] += 1; t[1] += s.c.n; t[2] = max(t[2], s.c.n)
    def state(s):
        m = s.c.ram; q = s.r(s.v['qlen'])
        return (bytes(x == 2 for x in m[s.d['UREACH']:s.d['UREACH'] + 608]), bytes(m[s.d['USHOWN']:s.d['USHOWN'] + 256]), q, bytes(m[0x16a00:0x16a00 + q]), s.r(0x206), s.r(0x208), bytes(m[0x21e:0x220]), bytes(m[0x220:0x230]))
B = [Build(sys.argv[1]), Build(sys.argv[2])]; R = random.Random(7); wrong = steps = cells = 0
def world():
    w, h = R.choice([(38, 16), (64, 40), (96, 64), (128, 60), (50, 90)]); area, wall = R.choice([(0x38, 0x7e), (0x46, 0x9e), (0x48, 0xfd), (0x4a, 0xfd), (0x34, 0xfe), (0x50, 0xfe)]); kind = R.randrange(4); g = [[0] * w for _ in range(h)]
    shut = lambda: R.randrange(wall, 256); free = lambda: R.randrange(0, wall)
    p = R.choice([0, .03, .2, .4]) if kind < 2 else 0
    for y in range(h):
        for x in range(w): g[y][x] = shut() if R.random() < p else free()
    if kind >= 1:                                  # rooms with doors
        a, b = R.choice([(6, 5), (10, 7), (16, 8), (3, 3)])
        for y in range(h):
            for x in range(w):
                if (x % a == 0 or y % b == 0) and R.random() > .06: g[y][x] = shut()
    return w, h, area, g
for n in range(int(sys.argv[3]) if len(sys.argv) > 3 else 60):
    w, h, area, g = world(); words = [R.randrange(65536) for _ in range(256)]; cx, cy = R.choice([R.randrange(-3, max(1, w - 32)), -2, w - 34]), R.choice([R.randrange(-3, max(1, h - 12)), -2, h - 14]); hx, hy = R.randrange(3, 34), R.randrange(1, 15); near = R.choice([0, 0, 0, 1, 3, 16])
    junk = bytes(R.randrange(256) for _ in range(0x3000)); first = True
    for b in B:
        m = b.c.ram; m[:] = bytes(0x20000); m[0x14200:0x14a80] = junk[:0x880]; m[0x21e:0x230] = junk[:18]
        for y in range(h): m[0x10000 + y * w:0x10000 + y * w + w] = bytes(g[y]); b.w(0xb00 + 2 * y, y * w); b.w(0xd00 + 2 * y, 0x7f)
        for k in range(256): b.w(0x1000 + 2 * k, words[k])
        m[0x61] = 0x40; m[0x5f] = 0x10; m[0x4e] = 4; m[0x2e49] = area
        for k, v in (('mapw', w), ('maph', h), ('cellx', max(0, cx)), ('celly', max(0, cy)), ('qlen', 0)): b.w(b.v[k], v)
        b.call('UnseenNew')
    for k in range(24):
        if k:
            dx, dy = R.choice([(1, 0), (-1, 0), (0, 1), (0, -1), (0, 0), (1, 1)]); cx = min(max(cx + dx, -4), max(0, w - 32)); cy = min(max(cy + dy, -4), max(0, h - 12))
            if R.random() < .1: hx, hy = R.randrange(-2, 41), R.randrange(-2, 18)
        change = [(R.randrange(h), R.randrange(w), R.randrange(256)) for _ in range(2)] if R.random() < .2 else []
        for b in B:
            m = b.c.ram; b.w(0x63, cx); b.w(0x65, cy); m[0x3a] = hx & 255; m[0x3b] = hy & 255; b.w(b.v['camx'], max(0, min(8 * cx + 16 + 8 * near, 8 * w - 256))); b.w(b.v['camy'], max(0, min(8 * cy, 8 * h - 128))); b.w(b.v['qlen'], 0)
            for y, x, t in change: m[0x10000 + y * w + x] = t
            b.call('Unseen', True)
        for part in range(R.choice([2, 4, 6])):
            for b in B:
                if part == 0: b.call('Scroll')
                b.call('UnseenStep')
            s = [b.state() for b in B]; steps += 1; cells += sum(s[0][0])
            if s[0] != s[1]:
                wrong += 1
                if wrong < 6: print(f'map {n} ({w} x {h}, area {area:02X}), way {k}, part {part}: different in', [q for q, i, j in zip(('reached', 'shown', 'queue length', 'queue', 'row', 'passes', 'sound', 'colours'), *s) if i != j])
            for b in B: b.w(b.v['qlen'], 0)
print(f'{steps} steps compared, {wrong} different; reached on average {cells / steps:.0f} of 608 cells')
for k in B[0].t: print(f'  {k}: memory accesses on average {B[0].t[k][1] // B[0].t[k][0]} -> {B[1].t[k][1] // B[1].t[k][0]}, at most {B[0].t[k][2]} -> {B[1].t[k][2]}')
