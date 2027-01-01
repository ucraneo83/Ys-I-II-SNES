"""song.py PIECE PREFIX   the piece for the SNES sound chip: drum strokes (drums2.py), bass and melody/chords (bp.py) as notes on the grid of the music, instruments made from the separated recording, at most 8 voices,
everything in 64 KB; played by the chip itself (dspplay). -> out/PIECE_notes.wav"""
import sys, os, subprocess, numpy as np, soundfile as sf, scipy.signal as ss; 
def notes(*a): import bp; return bp.notes(*a)
n, pre = int(sys.argv[1]), sys.argv[2]; HERE = os.path.dirname(os.path.abspath(__file__)); W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + '/work/drums'; os.makedirs('out', exist_ok=True); os.makedirs(f'tmp{n}', exist_ok=True)
from pieces import grid; L, st, ph = grid(n); hop = L / st; T0 = 2 + ph; SR = 44100; RT = 32000; SEC = L + 3
stem = {k: sf.read(f'sep/{pre}{n}_{k}.wav', dtype='float32')[0] for k in ('drums', 'bass', 'other')}
if os.path.exists(f'sep/{pre}{n}_vocals.wav'): stem['other'] = stem['other'] + sf.read(f'sep/{pre}{n}_vocals.wav', dtype='float32')[0]      # (no singing in these pieces: what it takes for a voice is melody)
f0 = lambda p: 440 * 2 ** ((p - 69) / 12); grid = lambda t: int(round((t - T0) / hop)); at = lambda s: T0 + s * hop
def proj(x, f, t, d): i = max(0, int(t * SR)); q = x[i:i + max(1024, int(d * SR))]; w = np.hanning(len(q)); return np.abs((q * w[:, None] * np.exp(-2j * np.pi * f * np.arange(len(q)) / SR)[:, None]).sum(0)) / w.sum() * 2 if len(q) > 512 else np.zeros(2)
def amp(x, p, t, d): return np.sqrt(sum(proj(x, f0(p) * h, t, d) ** 2 for h in (1, 2, 3, 4)))                    # left, right
# --- notes
def tidy(ev, x, lo, hi, most):
    q = {}
    for a, b, p, v in ev:
        if not lo <= p <= hi: continue
        s = grid(a); s = max(0, s); e = max(s + 1, grid(b)); 
        if s >= st: continue
        if (s, p) not in q or q[s, p][0] < e: q[s, p] = (min(e, st), v)
    o = [[s, e, p, amp(x, p, at(s) + .012, min(.16, (e - s) * hop)), v] for (s, p), (e, v) in sorted(q.items())]; keep = []
    for r in o:
        A = np.hypot(*r[3]); bad = any(u is not r and u[0] <= r[0] and u[1] > r[0] and u[2] < r[2] and r[2] - u[2] in (12, 19, 24, 28, 31) and A < np.hypot(*u[3]) * {12: .5, 19: .5, 24: .4, 28: .4, 31: .35}[r[2] - u[2]] for u in o)
        if not bad: keep.append(r)
    on = {}
    for r in sorted(keep, key=lambda r: -np.hypot(*r[3])):              # at most so many at once: the strongest, and always the highest
        if all(sum(1 for u in on.values() if u[0] <= s < u[1]) < most for s in range(r[0], r[1])): on[r[0], r[2]] = r
    return sorted(on.values(), key=lambda r: (r[0], r[2]))
import pickle; CP = f'tmp{n}/{pre}{n}.pickle'
if os.path.exists(CP) and os.path.getmtime(CP) > os.path.getmtime(f'sep/{pre}{n}_other.wav') and not os.getenv('NEW'): B, O = pickle.load(open(CP, 'rb'))
else:
    ev, _ = notes(f'sep/{pre}{n}_bass.wav', .45, .25, 70, 34, 330); B = tidy(ev, stem['bass'], 28, 55, 1); ev, _ = notes(f'sep/{pre}{n}_other.wav', .45, .28, 70, 100, 2500); O = tidy(ev, stem['other'], 45, 98, 5); pickle.dump((B, O), open(CP, 'wb'))
import json
if n == 3:                                                              # the separation gave this bass to the melody: the reading of the 27th, confirmed by a published tab
    B = [[s, e, p + 12 * (p < 28), amp(stem['other'], p + 12 * (p < 28), at(s) + .035, max(.09, min(.25, (e - s) * hop - .035))), 1.] for s, e, p in json.load(open(f'bass{n}.json'))]; md = np.median([np.hypot(*r[3]) for r in B]); [r.__setitem__(3, r[3] * np.clip(np.hypot(*r[3]), .6 * md, 1.5 * md) / (np.hypot(*r[3]) + 1e-9)) for r in B]
    low = {}; [low.__setitem__(s, r[2]) for r in B for s in range(r[0], r[1])]; O = [r for r in O if not (r[2] < 60 and any(s in low and r[2] - low[s] in (0, 12) for s in range(r[0], r[1])))]      # (it had found the bass there, too)
SHOW = np.load(f'show{n}.npy') if os.path.exists(f'show{n}.npy') else None; was = len(O)
if SHOW is not None: O = [r for r in O if r[2] - 28 >= SHOW.shape[0] or SHOW[r[2] - 28, max(0, r[0] - 1):r[1] + 1].max() > (.15 if r[4] > .6 else .3)]          # what the recording itself does not show there is no note
print(f'   {was - len(O)} notes dropped that the recording does not show')
print(f'piece {n}: bass {len(B)} notes, melody and chords {len(O)}, mostly {np.bincount([sum(1 for r in O if r[0] <= s < r[1]) for s in range(st)]).tolist()} at once')
# --- instruments: overtones and their course in time, measured where the notes sound; an attack and a ring of whole periods
RAM = bytearray(65536); DIR = 0x200; top = [0x400]; nsrc = [0]
jobs = []
def lift(u): return 10 ** (np.minimum(np.interp(u, (.02, .06, .1, .14, .18, .22, .26, .3, .34, .38, .42, .46), (0, .3, .9, 1.3, 2.3, 3.4, 4.5, 6.2, 8, 9.7, 11, 12.3)), 11) / 20)          # what the chip's interpolation takes away at this share of a sample's own rate (gauss.sh), given back beforehand
def put(x, loop=-1, name=''):                                          # (encoded together at the end; the size is known before)
    x = np.clip(np.round(x), -32000, 32000).astype('<i2'); k = nsrc[0]; x.tofile(f'tmp{n}/s{k}.s16'); size = (len(x) + 15) // 16 * 9; a = top[0]; assert a + size < 0xF000, 'sound memory is full'; jobs.append((k, a, size, loop, name)); RAM[DIR + k * 4:DIR + k * 4 + 4] = bytes([a & 255, a >> 8]) + (a + max(loop, 0) * 9).to_bytes(2, 'little'); top[0] += size; nsrc[0] += 1; return k
def tone(N, x, lo, hi, base, per, periods, name, att=.10):
    R = [r for r in N if lo <= r[2] < hi and r[1] - r[0] >= 2]; R = sorted(R, key=lambda r: -np.hypot(*r[3]))[:60]; fr = (0, .015, .035, .07, .12, .2); HH = []; f = f0(base); rate = f * per; M = min(24, int(per * .46), int(12500 / f))
    for r in R:
        v = np.array([[np.hypot(*proj(x, f0(r[2]) * h, at(r[0]) + t, .035 if r[2] > 57 else .06)) if f0(r[2]) * h < 15000 else 0 for h in range(1, 25)] for t in fr]); z = np.sqrt((v[2] ** 2).sum()) + 1e-6; HH.append(np.minimum(v / z, 1.5))
    H = np.percentile(HH, 40, axis=0); H = np.maximum(H - .02 * H.max(), 0); k = int(np.ceil(att * rate / 16)); ln = per * periods // 16; t = np.arange((k + ln) * 16); y = np.zeros(len(t)); rng = np.random.default_rng(1)
    for h in range(1, M + 1):
        g = np.interp(t / rate, fr, H[:, h - 1]); g[k * 16:] = g[k * 16]; g *= lift(h / per); y += g * np.sin(2 * np.pi * h * t / per + h * h * .7)
    y *= np.clip(t / (.004 * rate), 0, 1); q = np.abs(y).max(); late = np.interp([.05, .2], fr, H.sum(1)); print(f'   {name}: from {len(R)} notes, overtones {np.round(H[2][:8], 2).tolist()}'); return dict(src=put(y / q * 27000, k, name), rate=rate, base=f, peak=q / 27000 * 32768 / np.sqrt((H[2][:4] ** 2).sum()), fall=float(np.clip(late[1] / (late[0] + 1e-9), .2, 1)))
D = np.load(f'drums_{n}.npz'); dr = []; ok = [k for k in range(int(D['n'])) if len(D[f'p{k}']) * np.abs(D[f'w{k}']).max() > .8 or k == int(D['n']) - 1]
for k in ok:
    w = D[f'w{k}'].astype(float); S = np.abs(np.fft.rfft(w)) ** 2; c = np.cumsum(S) / S.sum(); hz = np.fft.rfftfreq(len(w), 1 / SR); hi = hz[np.searchsorted(c, .985)]; en = np.cumsum(w ** 2) / (w ** 2).sum(); T = min(.30, max(.05, np.searchsorted(en, .97) / SR)); rate = float(np.clip(hi * 2.6, 11000, 28000)); q = w[:int(T * SR)].copy(); m = int(.25 * len(q)); q[-m:] *= np.linspace(1, 0, m) ** 1.5; q = ss.resample(q, int(len(q) * rate / SR)); q = np.fft.irfft(np.fft.rfft(q) * lift(np.fft.rfftfreq(len(q))), len(q)); pk = np.abs(q).max(); dr.append((k, put(q / pk * 30000, -1, f'drum {k} ({rate:.0f} values a second, {T * 1000:.0f} ms, {len(D[f"p{k}"])} strokes)'), rate, pk / 30000 * 32768))
BI = tone(B, stem['bass' if n != 3 else 'other'], 28, 58, 38, 128, 2, 'bass', .16); OI = [(lo, hi, tone(O, stem['other'], lo, hi, b, per, 2, f'melody and chords {lo}-{hi - 1}', a)) for lo, hi, b, per, a in ((45, 60, 54, 96, .14), (60, 72, 66, 64, .12), (72, 99, 80, 32, .10)) if any(lo <= r[2] < hi for r in O)]
sh = subprocess.run([*(['wsl'] if os.name == 'nt' else []), 'bash', '-c', f'cd {W}/tmp{n}; ' + '; '.join(f'~/ys/notes2/brr s{k}.s16 s{k}.brr {l}' for k, _, _, l, _ in jobs)], capture_output=True, text=True, stdin=subprocess.DEVNULL).stderr.strip().split('\n')
for (k, a, size, l, name), say in zip(jobs, sh): q = open(f'tmp{n}/s{k}.brr', 'rb').read(); assert len(q) == size; RAM[a:a + size] = q; print(f'   {name}: {size} bytes, {say.split(",")[-1].strip()}')
print(f'   samples together {top[0] - 0x400} bytes'); open(f'tmp{n}/ram.bin', 'wb').write(RAM)
# --- voices: 0, 1 drums; 2 bass; 3 to 7 the rest. EV = (time in samples, order, register, value)
EV = []; w = lambda t, r, v, o=5: EV.append((int(t * RT), o, r, int(v) & 255))
def key(v, t, src, pitch, vl, vr, adsr, end=None):
    w(t - .004, 0x5C, 1 << v, 1); w(t - .0008, 0x5C, 0, 2); pitch = min(0x3FFF, int(round(pitch))); [w(t - .0006, v * 16 + r, x, 3) for r, x in ((0, vl), (1, vr), (2, pitch & 255), (3, pitch >> 8), (4, src), (5, adsr[0]), (6, adsr[1]), (7, 127))]; w(t, 0x4C, 1 << v, 6)
    if end: w(end, 0x5C, 1 << v, 1); w(end + .003, 0x5C, 0, 2)
def adsr(I): d = 0 if I['fall'] > .85 else 14 if I['fall'] > .5 else 17; return 0x80 | 15 | 7 << 4, 7 << 5 | d
def song(only, GR, name):
    global EV; EV = []
    K = 127 / .62          # a level of .5 in the recording is full volume of a voice
    hits = sorted((float(p) / SR + 60 / SR, -float(g) * pk, k, src, rate, pk * float(g)) for k, src, rate, pk in dr for p, g in zip(D[f'p{k}'], D[f'g{k}']) if g > .25); busy = [0., 0.]
    if only in ('', 'drums'):
        for t, _, k, src, rate, a in hits:
            if t > SEC: continue
            v = 0 if busy[0] <= busy[1] else 1; busy[v] = t + .12; g = min(127, a * K * GR['drums']); key(v, t, src, rate / RT * 4096, g, g, (0, 0))
    if only in ('', 'bass'):
        for s, e, p, a, _ in B: I = BI; g = np.minimum(127, a * I['peak'] * K * GR['bass']); key(2, at(s), I['src'], I['rate'] / RT * 4096 * f0(p) / I['base'], g[0], g[1], adsr(I), at(e) - .008)
    last = [0.] * 5; lost = 0
    if only in ('', 'other'):
        for s, e, p, a, _ in O:
            I = next(i for lo, hi, i in OI if lo <= p < hi); c = [k for k in range(5) if last[k] <= at(s) + .001]
            if not c: lost += 1; continue
            k = min(c, key=lambda k: last[k]); last[k] = at(e); g = np.minimum(127, a * I['peak'] * K * GR['other']); key(3 + k, at(s), I['src'], I['rate'] / RT * 4096 * f0(p) / I['base'], g[0], g[1], adsr(I), at(e) - .008)
    ED, FB, EV_ = (0, 0, 0) if only else ECHO
    for r, v in ((0x6C, 0x20), (0x5D, DIR >> 8), (0x0C, 127), (0x1C, 127), (0x2C, EV_), (0x3C, EV_), (0x4D, 0xF8 if ED else 0), (0x0D, FB), (0x6D, ESA), (0x7D, ED), (0x2D, 0), (0x3D, 0), (0x5C, 0), *((i * 16 + 15, c & 255) for i, c in enumerate((-1, 8, 23, 36, 36, 23, 8, -1)))): EV.append((0, 0, r, v))
    if ED: EV.append((16000, 0, 0x6C, 0))                              # (the echo writes into its memory once its new length holds)
    EV.sort(); m = []                                                       # key on and off of several voices at the same sample are one write
    for t, o, r, v in EV:
        if m and r in (0x4C, 0x5C) and v and any(q[0] == t and q[2] == r and q[3] for q in m[-24:]): q = next(q for q in m[-24:][::-1] if q[0] == t and q[2] == r and q[3]); q[3] |= v
        else: m.append([t, o, r, v])
    open(f'tmp{n}/{name}.txt', 'w', newline='\n').write(''.join(f'{t} {r} {v}\n' for t, o, r, v in m)); return lost, len(m)
def play(names):
    subprocess.run([*(['wsl'] if os.name == 'nt' else []), 'bash', '-c', f'cd {W}/tmp{n}; ' + ' '.join(f'~/ys/notes2/dspplay ram.bin {q}.txt {SEC} {q}.s16 &' for q in names) + ' wait'], check=True, stdin=subprocess.DEVNULL); return [np.fromfile(f'tmp{n}/{q}.s16', '<i2').reshape(-1, 2).astype(np.float32) / 32768 for q in names]
ECHO = tuple(map(int, os.getenv('ECHO', {3: '6,40,18', 5: '9,50,26'}.get(n, '0,0,0')).split(','))); ESA = 0x100 - ECHO[0] * 8 if ECHO[0] else 0xFF; assert top[0] <= ESA << 8, 'no room for the echo'; print(f'   echo: {ECHO[0] * 16} ms, {ECHO[0] * 2} KB; free {(ESA << 8) - top[0]} bytes')
G3 = ('drums', 'bass', 'other'); one = dict.fromkeys(G3, 1.); [song(g, one, g) for g in G3]; y = play(G3); rms = lambda q: float(np.sqrt((q ** 2).mean())); want = {g: rms(stem[g][:int(SEC * SR)]) for g in G3}; GR = {g: want[g] / (rms(q) + 1e-9) for g, q in zip(G3, y)}
TILT = dict(zip(G3, map(float, os.getenv('TILT', {3: '1.2,1.35,.85', 5: '1.1,.9,.97'}.get(n, '1,1,1')).split(',')))); GR = {**GR, **({'bass': GR['other']} if n == 3 else {})}; GR = {g: GR[g] * TILT[g] for g in G3}; lost, cmds = song('', GR, 'all'); y = play(['all'])[0]
while np.abs(y).max() > .96 and min(GR.values()) > .1: GR = {g: v * .8 for g, v in GR.items()}; lost, cmds = song('', GR, 'all'); y = play(['all'])[0]
print(f'   gains {({g: round(v, 2) for g, v in GR.items()})}, {lost} notes without a voice, {cmds} commands; level {rms(y):.3f}, highest {np.abs(y).max():.2f}')
sf.write(f'out/{n}_notes.wav', y, RT)
