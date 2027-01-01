#!/usr/bin/env python3
"""snd_conv.py LOG_DIR OUT.bin   the logs of the original's sound chip (run_snd_all.sh) -> everything the SNES sound chip needs, as it lies in its memory from $0A00 on:
$0A00 directory (DIR), $0C00 per number 0-$5F: address of its header (0 = none); samples; headers: per track "channel (+ 6 = effect), address", 255; tracks.
A track: 00-1F level, then the next step; 20-3F level; 40-7F wait 1-64 steps; 80-BF lo: pitch; C0 n: sample; C1 l r: volumes; C2 n: noise of this rate; C3: a wave again;
C4: silent; C5 lo hi n: play n bytes from there (no C5 inside); C7 lo hi: go on there; C8: the track ends."""
import glob, math, os, re, sys
D, OUT = sys.argv[1:3]; ORG = 0x0A00; MUSIC = 0x12; CLK = 3579545
S = {}
for f in sorted(glob.glob(D + '/*_*.txt')): S.setdefault(int(os.path.basename(f)[-6:-4], 16), open(f).read().split('\n')[:-1])
if os.environ.get('YS_SNDONLY'): only = {int(x, 16) for x in os.environ['YS_SNDONLY'].split()}; S = {k: v for k, v in S.items() if k in only}          # one set of sounds (Ys II)
# --- per number: steps, each the state of the channels the number holds: (on, period, level, pan, noise, wave)
def parse(L):
    st = [None] * 6; rows = []; held = 0
    for l in L[:-1]:
        p = l.split(' | '); m = re.search(r' A(\w\w)$', l); p[-1] = re.sub(r' A\w\w$', '', p[-1])
        for q in p[1:]: c, r = q.split(': '); on, fr, ct, am, no, wv = r.split(); ct = int(ct, 16); no = int(no, 16); st[int(c)] = (ct >> 7, int(fr) or 4096, ct & 31, int(am, 16), no & 31 if no & 128 else -1, wv)
        rows.append((int(m[1], 16), list(st)))
    e = L[-1].split(); return rows, int(e[1]) if e[0] == 'loop' else None
db = lambda x: 10 ** (-x / 20)
gain = [0] + [db(1.5 * (31 - v)) for v in range(1, 32)]; side = lambda p: db(3 * (15 - p)) if p else 0
# --- samples: a wave at 4, 2, 1 or 1/2 samples per step
def brr(t):
    def block(x, h, last):                        # the best of all shifts and filters
        best = None
        for fi in range(4):
            if fi and h is None: continue
            for sh in range(13):
                a, b = h or (0, 0); e = 0; nib = []
                for v in x:
                    pr = 0 if fi == 0 else a - (a >> 4) if fi == 1 else 2 * a + (-3 * a >> 5) - b + (b >> 4) if fi == 2 else 2 * a + (-13 * a >> 6) - b + (3 * b >> 4)
                    q = max(-8, min(7, round((v - pr) * 2 / (1 << sh)))); s = max(-16384, min(16383, (q << sh >> 1) + pr)); e += (s - v) ** 2; nib.append(q & 15); b, a = a, s
                if best is None or e < best[0]: best = (e, bytes([sh << 4 | fi << 2 | last * 3] + [nib[i] << 4 | nib[i + 1] for i in range(0, 16, 2)]), (a, b))
        return best
    out = b''; h = None; err = 0
    for i in range(0, len(t), 16): e, b, h = block(t[i:i + 16], h, i + 16 >= len(t)); out += b; err += e
    return out, math.sqrt(err / len(t))
samples = []; index = {}; OWN = 48 if 'YS_OWN' in os.environ else 0          # YS_OWN=address: one piece of music by itself (Ys II): its header, its waves (numbers 48 on) and its tracks lie there, OUT begins with its part of the directory (60 bytes)
def sample(w, u):
    if (w, u) not in index:
        v = [int(w[i:i + 2], 16) for i in range(0, 64, 2)]; mid = sum(v) / 32; v = [(x - 15.5) * 1000 for x in v]; dc = sum(v) / 32; v = [round(x - dc * (1 if max(abs(y - dc) for y in v) < 16300 else 0)) for x in v]
        t = [x for x in v for _ in range(int(u))] if u >= 1 else [(v[i] + v[i + 1]) // 2 for i in range(0, 32, 2)]
        index[w, u] = len(samples) + OWN; samples.append(brr(t)); 
    return index[w, u]
RATES = [0, 16, 21, 25, 31, 42, 50, 63, 83, 100, 125, 167, 200, 250, 333, 400, 500, 667, 800, 1000, 1333, 1600, 2000, 2667, 3200, 4000, 5333, 6400, 8000, 10667, 16000, 32000]
def noise(n): f = CLK / 64 / ((31 - n) or .5); return min(range(1, 32), key=lambda i: abs(math.log(RATES[i] / f)))
P = {n: parse(L) for n, L in S.items()}
peak = {n: max(sum(gain[s[2]] * side(max(s[3] >> 4, s[3] & 15)) for c, s in enumerate(st) if s and s[0] and held >> c & 1) for held, st in rows) for n, (rows, _) in P.items()}; print('loudest moments:', ' '.join(f'{n:02X}:{v:.1f}' for n, v in sorted(peak.items(), key=lambda t: -t[1])[:16])); loud = max(3.5, max((v for n, v in peak.items() if n < MUSIC), default=0))          # a few effects with four to six channels at once may touch the limit for a moment
M = 25          # with the disc at 224 of 255 (MSUFULL): one voice at full level is 22 % of the disc's full level, as on the console; print(f'volume {M:.0f} of 127')
def own_loop(rows, c):                               # a piece whose voices repeat after different times never repeats as a whole: (begin, length) of this voice's own loop, or None
    q = [r[1][c] if r[0] >> c & 1 else None for r in rows]; ids = {}; q = [ids.setdefault(v, len(ids)) for v in q]; N = len(q); tail = q[-600:]
    for p in range(60, N // 2):
        if q[N - 600 - p:N - p] == tail:
            a = N - p - 1
            while a >= 0 and q[a] == q[a + p]: a -= 1
            if N - (a + 1) >= 2 * p: return a + 1, p
    return None
tracks = {}
for n, (rows, loop) in sorted(P.items()):
    whole = rows, loop
    for c in range(6):
        rows, loop = whole
        if loop is None and len(rows) >= 9000:
            k = own_loop(rows, c)
            if k: rows = rows[:k[0] + k[1]]; loop = k[0]; print(f'  sound {n:02X}, voice {c}: a loop of its own, {k[1]} steps from {k[0]} on')
        hold = [h >> c & 1 for h, _ in rows]
        if not any(hold): continue
        a = hold.index(1); z = len(hold) - hold[::-1].index(1) + (0 if loop else 0); low = {}
        for h, st in rows[a:z + 1]:
            s = st[c]
            if s and s[0] and s[4] < 0 and s[2]: low[s[5]] = min(low.get(s[5], 9999), s[1])
        use = {w: 4 if p >= 112 else 2 if p >= 56 else 1 if p >= 28 else .5 for w, p in low.items()}; T = []; cur = {}; wait = 0; mark = None
        def put(*b): T.append(bytes(b))
        def flush():
            global wait
            while wait > 0: k = min(64, wait); put(0x3F + k); wait -= k
        wait = a
        for i in range(a, z):
            if loop is not None and i == loop and i > a or loop is not None and loop <= a and i == a: flush(); mark = len(T); cur = {}
            s = rows[i][1][c]; new = {}
            if not s or not s[0] or not s[2]: new['lev'] = 0
            else:
                nz = s[4] >= 0; k = 1.6 if nz else 1; new['vol'] = tuple(min(127, round(M * side(x) * k)) for x in (s[3] >> 4, s[3] & 15)); new['noise'] = noise(s[4]) if nz else -1; new['lev'] = s[2]
                if not nz: u = use[s[5]]; new['smp'] = sample(s[5], u); new['pit'] = min(0x3FFF, round(CLK / s[1] * u / 32000 * 4096))
            ch = {k: v for k, v in new.items() if cur.get(k) != v}
            if ch: flush()
            if 'smp' in ch: put(0xC0, ch['smp'])
            if 'pit' in ch: put(0x80 | ch['pit'] >> 8, ch['pit'] & 255)
            if 'vol' in ch: put(0xC1, *ch['vol'])
            if 'noise' in ch and (ch['noise'] >= 0 or cur.get('noise', -1) >= 0): put(*((0xC2, ch['noise']) if ch['noise'] >= 0 else (0xC3,)))
            cur.update(new)
            if 'lev' in ch: put(ch['lev'])            # and this step is over
            else: wait += 1
        flush()
        if loop is None: put(0xC8)
        tracks[n, c] = (T, mark if loop is not None else None)
raw = sum(len(b) for T, _ in tracks.values() for b in T)
# --- into the memory of the chip: what was there before is played again (C5)
mem = bytearray(); at = lambda: ORG + len(mem); put16 = lambda o, v: mem.__setitem__(slice(o, o + 2), bytes([v & 255, v >> 8])); own_dir = bytearray()
if OWN: ORG = int(os.environ['YS_OWN'], 16)
else: mem += bytes(0x200 + 0xC0)
def waves():
    for i, (b, _) in enumerate(samples):
        if OWN: own_dir.extend(bytes([at() & 255, at() >> 8]) * 2)
        else: put16(i * 4, at()); put16(i * 4 + 2, at())
        mem.extend(b)
if not OWN: waves()
heads = {}
for n in sorted(P): heads[n] = at(); OWN or put16(0x200 + n * 2, at()); mem += bytes(3 * sum(1 for k in tracks if k[0] == n) + 1)
if OWN: assert len(P) == 1 and len(samples) <= 15; waves()
base = len(mem); seen = {}; lit = []                 # seen: 4 bytes -> places in mem; lit: per byte of mem: 1 = a literal token starts here, 2 = inside one, 0 = not usable
lit = [0] * base; fill = {n: heads[n] - ORG for n in heads}; saved = 0
order = sorted(tracks, key=lambda k: -sum(map(len, tracks[k][0]))); SLOT = os.environ.get('YS_SLOT'); parts = {}; rest = None          # YS_SLOT=FILE: the effects lie there always, the pieces of music one at a time in the same place behind them (docs/DRUMS.md)
if SLOT: order.sort(key=lambda k: (k[0] < MUSIC, k[0] if k[0] < MUSIC else 0))
for key in order:
    if SLOT and key[0] < MUSIC and key[0] not in parts:
        if rest is None:
            own = len(mem)                               # YS_SLOTAT: the slot's place, the same for all areas of Ys II
            if 'YS_SLOTAT' in os.environ: k = int(os.environ['YS_SLOTAT'], 16) - ORG - own; assert k >= 0, f'the effects end at ${ORG + own:04X}'; mem += bytes(k); lit += [0] * k
            rest = len(mem)
        elif parts: parts[last] = bytes(mem[rest:])
        del mem[rest:], lit[rest:]; seen = {k: [q for q in v if q + 4 <= rest] for k, v in seen.items()}; parts[key[0]] = b''; last = key[0]
    T, mark = tracks[key]; n, c = key; o = fill[n]; mem[o] = c + (6 if n >= MUSIC else 0); put16(o + 1, at()); fill[n] = o + 3; i = 0; home = None
    while i < len(T):
        if i == mark: home = at()
        end = mark if mark is not None and i < mark else len(T); s = b''; j = i
        while j < end and len(s) + len(T[j]) <= 255 and T[j][0] < 0xC5: s += T[j]; j += 1
        best = (0, 0, 0)
        if len(s) >= 4:
            for q in seen.get(s[:4], ())[-400:]:
                k = 0; tok = i; good = 0
                while tok < j and mem[q + k:q + k + len(T[tok])] == T[tok] and lit[q + k] == 1: k += len(T[tok]); tok += 1; good = k
                if good > best[0]: best = (good, q, tok)
        if best[0] > 5: mem += bytes([0xC5, ORG + best[1] & 255, ORG + best[1] >> 8, best[0]]); lit += [0] * 4; saved += best[0] - 4; i = best[2]; continue
        q = len(mem); mem += T[i]; lit += [1 if T[i][0] < 0xC5 else 0] + [2] * (len(T[i]) - 1); i += 1
        for r in range(max(0, q - 3), len(mem) - 3):
            if lit[r] == 1 and (not seen.setdefault(bytes(mem[r:r + 4]), []) or seen[bytes(mem[r:r + 4])][-1] < r): seen[bytes(mem[r:r + 4])].append(r)
    if mark is not None: mem += bytes([0xC7, home & 255, home >> 8]); lit += [0] * 3
for n in fill: mem[fill[n]] = 255
if SLOT:
    parts[last] = bytes(mem[rest:]); del mem[rest:]; big = max(map(len, parts.values())); print(f'slot at ${ORG + rest:04X}, {big} bytes: ' + ', '.join(f'{n:02X} {len(b)}' for n, b in parts.items()))
    with open(SLOT, 'wb') as f: f.write(bytes([ORG + rest & 255, ORG + rest >> 8, big & 255, big >> 8, len(parts)]) + b''.join(bytes([n, len(b) & 255, len(b) >> 8]) for n, b in parts.items()) + b''.join(parts.values()))
print(f'{len(P)} sounds, {len(tracks)} tracks: {raw} bytes, {len(mem) - base} after shortening; {len(samples)} samples, {sum(len(b) for b, _ in samples)} bytes, worst error {max(e for _, e in samples) / 155:.1f} %; memory to ${ORG + len(mem):04X}')
if OWN: assert ORG + len(mem) <= 0xB700; open(OUT, 'wb').write(own_dir.ljust(60, b'\0') + mem); sys.exit(0)
STORE = int(os.environ.get('YS_STORE', 'A000'), 16); mem = mem[:own] if SLOT and rest is not None else mem; assert ORG + len(mem) <= STORE, 'the store of the stream begins there'; open(OUT, 'wb').write(mem)
