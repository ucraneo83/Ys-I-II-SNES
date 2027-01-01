#!/usr/bin/env python3
"""sound_check.py list | check REGS.txt   the voices of the SNES against the original's log of the same sound: pitch, level on both sides, noise; the wave is told by its sample"""
import glob, math, os, re, sys
D = os.getenv('YS_SNDDIR', os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/snd')) + '/'; S = {}          # (Ys II: test/run_sound2.sh)
for f in sorted(glob.glob(D + '*_*.txt')): S.setdefault(int(os.path.basename(f)[-6:-4], 16), open(f).read().split('\n')[:-1])
W = os.getenv('YS_PART', ''); A = [n for n in S if not W or (n < 0x12) == (W != 'effects') and (W == 'effects' or (n in (2, 5, 7)) == (W == 'music1'))]          # YS_PART: music1, music2, effects
S = {n: S[n] for n in A if not os.getenv('YS_SNDONLY') or f'{n:02X}' in os.getenv('YS_SNDONLY').split()}
if sys.argv[1] == 'list': print(' '.join(f'{n:02X}:{min(12000, len(L) - 1 + (60 if L[-1].startswith("loop") else 0))}' for n, L in sorted(S.items()))); sys.exit()
CLK = 3579545; mem = open(os.getenv('YS_SNDBIN', D + 'sound.bin'), 'rb').read(); DIR = [mem[i * 4] | mem[i * 4 + 1] << 8 for i in range(48)]; SIZE = {}
for i, a in enumerate(DIR):
    if a and a != 0: p = a - 0xA00; n = 0
    else: break
    while True:
        n += 16
        if mem[p] & 1: break
        p += 9
    SIZE[i] = n
if os.getenv('YS_OWN'):           # Ys II with drums: a piece of the chip's own has its own waves, 48 on (tools/build_drums2.py; one piece a run; test/sound.lua waits 20 pictures after every loading, so its beginning is not in the log)
    q = open(os.environ['YS_OWN'], 'rb').read()
    for i in range(15):
        a = q[i * 4] | q[i * 4 + 1] << 8
        if not a: break
        p = a - 0x28A0 + 60; n = 16
        while not q[p] & 1: p += 9; n += 16
        SIZE[48 + i] = n
def orig(L):
    st = [None] * 6; rows = []
    for l in L[:-1]:
        p = l.split(' | '); held = int(re.search(r' A(\w\w)$', l)[1], 16); p[-1] = re.sub(r' A\w\w$', '', p[-1])
        for q in p[1:]: c, r = q.split(': '); st[int(c)] = r.split()
        row = []
        for c in range(6):
            s = st[c]; ct = int(s[2], 16) if s else 0
            if not s or not held >> c & 1 or not ct & 128 or not ct & 31: row.append(None); continue
            am = int(s[3], 16); no = int(s[4], 16); lv = [None if not x else -1.5 * (31 - (ct & 31)) - 3 * (15 - x) for x in (am >> 4, am & 15)]; row.append(('n' if no & 128 else CLK / 32 / (int(s[1]) or 4096), lv, s[5]))
        rows.append(row)
    e = L[-1].split()
    if e[0] == 'loop': rows += rows[int(e[1]):] * 3
    return rows
def ours(l):
    q = l.split(); r = []
    for v in range(6):
        b = bytes.fromhex(q[1 + v]); g = b[5]; noise = int(q[7], 16) >> v & 1
        if not g: r.append(None); continue
        r.append(('n' if noise else (b[2] | b[3] << 8) / 4096 * 32000 / SIZE.get(b[4], 32), [20 * math.log10(max(x, .3) / 127 * g / 127) for x in b[:2]], b[4]))
    return r
G = {}; cur = None; heard = [0, 0, 0]          # voices with a level; those whose level the chip really has; that give out something
for l in open(sys.argv[2]).read().split('\n'):
    if l.startswith('sound'): cur = int(l[6:], 16); G[cur] = []
    elif cur is not None and l:
        G[cur].append(ours(l))
        for q in l.split()[1:7]: b = bytes.fromhex(q); heard[0] += b[5] > 0; heard[1] += b[5] > 0 and abs(b[6] - b[5]) <= 1; heard[2] += b[5] > 8 and b[7] not in (0, 255)
    elif l: print(l)
bad = 0; allhz = []; alldb = []; waves = {}
for n, L in sorted(S.items()):
    rows = orig(L); g = G.get(n, []); best = None
    if not g: print(f'{n:02X}: was not played'); bad += 1; continue
    M = 38
    def same(a, b):
        if a is None or b is None: x = a or b; return x is None or max(v if v is not None else -99 for v in x[1]) + (0 if x is a else 10.4) < -30
        if (a[0] == 'n') != (b[0] == 'n') or not a[0] or not b[0]: return False
        return a[0] == 'n' or abs(math.log2(a[0] / b[0])) < .03
    drift = lambda k: round(k * (60.15 / 60.0988 - 1)) if os.getenv("YS_SNDONLY") else 0          # the chip makes 60.15 steps a second, the picture comes 60.10 times: long pieces
    def score(off): return sum(all(any(same(o, r[c]) for d in (-1, 0, 1) if 0 <= k + drift(k) + off + d < len(rows) for o in [rows[k + drift(k) + off + d][c]]) or not 0 <= k + drift(k) + off < len(rows) for c in range(6)) for k, r in enumerate(g))
    off = max(range(-4, 40 if os.getenv("YS_OWN") else 5), key=score); ok = score(off); wrong = len(g) - ok
    for k, r in enumerate(g):
        if 0 <= k + drift(k) + off < len(rows):
            for c in range(6):
                a, b = rows[k + drift(k) + off][c], r[c]
                if a and b and a[0] != 'n' and b[0] != 'n' and same(a, b):
                    allhz.append(abs(math.log2(a[0] / b[0])) * 1200); waves.setdefault(b[2], {}).setdefault(a[2], 0); waves[b[2]][a[2]] += 1
                    for x, y in zip(a[1], b[1]):
                        if x is not None and x > -30: alldb.append(y - x)
    if wrong > len(g) * .02 + 1: bad += 1; print(f'{n:02X}: {wrong} of {len(g)} pictures differ')
alldb.sort(); med = alldb[len(alldb) // 2] if alldb else 0
print(f'{len(S)} sounds, {bad} wrong; pitch off by {sum(allhz) / max(1, len(allhz)):.1f} cents on average, at most {max(allhz or [0]):.0f}; level {med:.1f} dB below full, spread {alldb[len(alldb) // 50] - med:.1f} to {alldb[-len(alldb) // 50] - med:+.1f} dB' if alldb else f'{len(S)} sounds, nothing to compare')
w = [s for s, d in waves.items() if max(d.values()) < .9 * sum(d.values())]; print('samples that stand for one wave each:', len(waves) - len(w), 'of', len(waves), f'; the chip has the level in {100 * heard[1] // max(1, heard[0])} % of the pictures, {heard[2]} times a voice gave out something'); sys.exit(bad > 0)
