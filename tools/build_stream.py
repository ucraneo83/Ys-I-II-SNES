#!/usr/bin/env python3
"""build_stream.py MSU_DIR OUT_DIR   the CD's music and speech of Ys I for the SNES's own sound chip: one pass of each piece with an exact loop, mono, BRR.
Reads the files of build_msu.py (from the user's own disc). OUT_DIR/stream.bin: chunks of 153 bytes = 17 blocks (102 bytes for the ports 1 and 2, then 51 for port 3: src/stream.asm);
YS_CUT=dir: beginning and loop are chosen as in the files there (for a recording without its drums: as with them). OUT_DIR/stream.txt: per piece number, first chunk, chunk of the loop (-1: played once), chunks, divider of the rate (128000 / divider values a second)"""
import os, subprocess, sys, tempfile, numpy as np
src, out = sys.argv[1:3]; T = os.path.dirname(os.path.abspath(__file__)); CH = 17 * 16
# piece: from where on it repeats itself (seconds, rough), length of the loop (seconds), divider
LOOP = {3: (7, 60.939, 11), 4: (7, 40.009, 11), 5: (16, 62.498, 11), 6: (11, 79.375, 11), 7: (11, 69.899, 11), 17: (10, 34.524, 11), 18: (7, 128.175, 11), 19: (20, 54.982, 11)}
ONCE = {29: 17, 30: 19, 31: 19, 96: 20, 100: 17, 104: 17, 21: 20, 22: 19, 28: 20, 23: 19}          # 21: the opening and the title's theme, 22: the beginning, 28 and 23: the end
LENGTH = {22: 115, 28: 60, 23: 119}                    # seconds that are needed of a piece
TWO = os.environ.get('YS_BOOK') == '2'
if TWO:                             # Ys II has twice as much sound: 5 bytes a block instead of 9 (vqstream.c), chunks of 30 blocks, before them 14 chunks with the books of the piece; the sound chip unpacks them (sound2.spc)
    LOOP = {n: (.35, sec, d) for n, sec, d in ((8, 83.406, 15), (9, 91.409, 15), (10, 60.547, 17), (11, 63.054, 17), (12, 66.942, 15), (13, 56.354, 15), (14, 88.315, 15), (15, 81.099, 15), (16, 100.763, 16), (17, 34.524, 12), (20, 222.057, 15))}
    ONCE = {**{n: 27 for n in [21, 24, 25, 26, 27, *range(32, 44)]}, 25: 28, 35: 24, 39: 26, 40: 26, 42: 25}; LENGTH = {}
    # the dividers: every piece got what it had to have, then the room that was left went where most of the CD can be heard again for it, piece by piece (loudness in 22 bands of hearing, music counts more: it is heard over and over)
    # 17, the bosses' music, is short and full of cymbals; with more values a second its store runs dry while another area's sounds come in
if os.environ.get('YS_ONLY'): k = set(map(int, os.environ['YS_ONLY'].split())); LOOP = {n: v for n, v in LOOP.items() if n in k}; ONCE = {n: v for n, v in ONCE.items() if n in k}
tmp = tempfile.mkdtemp(); subprocess.run(['gcc', '-O3', '-march=native', '-ffast-math', '-w', '-o', tmp + '/stream', T + '/vqstream.c', '-lm'], check=True)
def load(n, src=src): return np.fromfile(f'{src}/ys-snes-{n}.pcm', '<i2', offset=8).reshape(-1, 2).astype(np.float32).mean(1)
def resample(x, ratio, cut):          # windowed sinc; ratio = new rate / old rate; cut = highest frequency kept (of the old rate, 0..0.5)
    N = int(len(x) * ratio); W = int(np.ceil(16 / (2 * cut))); y = np.empty(N, np.float32); k = np.arange(-W, W + 1)
    p = np.concatenate([np.zeros(W + 2, np.float32), x, np.zeros(W + 4, np.float32)])
    for s in range(0, N, 16384):
        t = np.arange(s, min(N, s + 16384)) / ratio; i = np.floor(t).astype(int); d = k[None, :] - (t - i)[:, None]; h = 2 * cut * np.sinc(2 * cut * d) * (.5 + .5 * np.cos(np.pi * d / (W + 1))); y[s:s + len(t)] = (p[i[:, None] + W + 2 + k[None, :]] * h).sum(1)
    return y
def finetune(x, a, P):                # the loop to the sample: where the wave after P fits best the one at a
    q = x[a:a + 88200]; c = a + P; r = x[c - 2205:c + 88200 + 2205]; n = 1 << 18; X = np.fft.irfft(np.fft.rfft(r, n) * np.conj(np.fft.rfft(q, n)))[:4410]; k = int(X.argmax()); s = r[k:k + 88200]
    return P + k - 2205, float((q * s).sum() / np.sqrt((q * q).sum() * (s * s).sum()))
LOUD = float(os.environ.get('YS_LOUD', '6')); CEIL = 29500; VOICES = 1.5; TOP = -10          # the disc is quiet beside the sound chip's own pieces and the effects: the music gets LOUD dB more, everything else up to that as long as its loud parts stay under TOP (dB below full). CEIL: no peak above it. VOICES: Ys II's tighter packing shoots over its peaks by a quarter, and beyond 16 bits the chip makes a click of it; so its sound lies lower on the cartridge, and a second voice plays it too (sound2.spc)
CHIP = (0, .5, 1.1, 2, 2.9, 4.3, 5.7, 7.4, 9.4, 11.5, 12.9)          # what the sound chip's own filter takes away, in dB, at .06, .10, ... .46 of the rate (measured in recordings of Snes9x)
def bright(y, most, loop):                # so that much more of it beforehand, at most so many dB: without it snares and cymbals sound as if behind a curtain
    m = len(y); y = np.concatenate([y, y[loop:loop + 4096] if loop >= 0 else np.zeros(4096, np.float32)]); f = np.fft.rfftfreq(len(y)); return np.fft.irfft(np.fft.rfft(y) * 10 ** (np.minimum(np.interp(f, .06 + .04 * np.arange(11), CHIP), most) / 20), len(y))[:m].astype(np.float32)
def stored(y, most, loop, rate, top): # y with its treble raised; where that would go over top, less of the treble for a moment, so that the hits of the drums keep their force
    b = bright(y, most, loop) - y; g = np.clip((top - np.abs(y)) / np.maximum(np.abs(b), 1), 0, 1); h = max(2, int(rate * .002)); g = np.lib.stride_tricks.sliding_window_view(np.pad(g, h, constant_values=1), 2 * h + 1).min(1); g = np.convolve(np.pad(g, h, mode='edge'), np.ones(2 * h + 1) / (2 * h + 1), 'valid'); return (y + g * b).astype(np.float32), 100 * (g < .7).mean()
def louder(y, rate, loop):            # y: the values; loop: from where on they repeat (-1: never). Only the short peaks (drums) are held down, 3 ms ahead of time, let go in 0.12 s
    m = len(y) // int(rate / 10) * int(rate / 10); r = np.sqrt((y[:m].reshape(-1, int(rate / 10)) ** 2).mean(1)); r = r[r > 50]; was = 20 * np.log10(np.percentile(r, 90) * .9 / 32768); db = LOUD if loop >= 0 else min(LOUD, max(0, TOP - was))
    z = np.concatenate([y, y[loop:]]) if loop >= 0 else y; z = z * 10 ** (db / 20); w = np.minimum(1, CEIL / .9 / np.maximum(np.abs(z), 1)); h = max(2, int(rate * .003)); p = np.pad(w, h, constant_values=1)
    w = np.lib.stride_tricks.sliding_window_view(p, 2 * h + 1).min(1); k = 1 - np.exp(-1 / (rate * .12)); e = 1.; g = np.empty(len(w))
    for i, v in enumerate(w.tolist()): e = min(v, e + (1 - e) * k); g[i] = e
    g = np.convolve(np.pad(g, h, mode='edge'), np.ones(h + 1) / (h + 1), 'same')[h:-h]; z = z * np.minimum(1, g)
    if loop >= 0: z = np.concatenate([z[:loop], z[len(y):]])          # (the second time round: its end fits its beginning)
    m = len(z) // int(rate / 10) * int(rate / 10); q = np.sqrt((z[:m].reshape(-1, int(rate / 10)) ** 2).mean(1)); return z.astype(np.float32), f'{db:+.1f} dB (loud parts {was:.1f} -> {20 * np.log10(np.percentile(q[q > 50], 90) * .9 / 32768):.1f}, held down {100 * (g < .97).mean():.0f} % of the time)', 100 * (g < .97).mean()
SCENES = (21, 24, 25, 26, 27) if TWO else (21, 22, 23, 28); ALL = LOUD; BRIGHT = {n: 10 for n in [*LOOP, *ONCE]}; LOUDER = {17: 3} if TWO else {}
for k in os.environ.get('YS_TRY', '').split(): n_, d_, b_, l_ = k.split(':'); n_ = int(n_); LOOP[n_] = (*LOOP[n_][:2], int(d_)); BRIGHT[n_] = float(b_); LOUDER[n_] = float(l_)          # for trials: piece:divider:brighter:louder
blob = b''; lines = []; when = []; first = 0; WHOLE = {17} if TWO else set(LOOP)          # pieces in whole blocks of 9 bytes: all music of Ys I. Everything else has 5 bytes a block, which is rougher: Ys II has twice as much sound, there only 17 is whole, short and full of cymbals
if os.environ.get('YS_WHOLE'): WHOLE = set(map(int, os.environ['YS_WHOLE'].split()))
subprocess.run(['gcc', '-O2', '-w', '-o', tmp + '/whole', T + '/stream.c', '-lm'], check=True)
if os.environ.get("YS_LOOPS", "1") == "0": LOOP = {}          # YS_LOOPS=0: without the music, for trials
for n in list(LOOP) + list(ONCE):
    tight = n not in WHOLE; CH = (30 if tight else 17) * 16; x = load(n); o = load(n, os.environ['YS_CUT']) if 'YS_CUT' in os.environ else x; div = LOOP[n][2] if n in LOOP else ONCE[n]; rate = 128000 / div; on = np.flatnonzero(np.abs(o) > 60); beg = max(0, on[0] - 400); beg = min(beg, 7350) if n in SCENES else beg          # (the sound of a cutscene keeps its place, but for the sixth of a second that its books take on their way)
    if n in LOOP:
        tries = [finetune(o, int((LOOP[n][0] + d) * 44100), round(LOOP[n][1] * 44100))[::-1] + (d,) for d in (np.arange(0, 9.6, .25) if TWO else np.arange(0, 6, .5))]; top = max(t[0] for t in tries); best = next(t for t in tries if t[0] > top - .06);          # the earliest place that is about as good as the best: what lies before it is on the cartridge twice
        fit, P, d = best; a = int((LOOP[n][0] + d) * 44100); f = 4410        # crossing over in a tenth of a second
        w = np.linspace(0, 1, f); x = x.copy(); x[a + P - f:a + P] = x[a + P - f:a + P] * np.sqrt(1 - w) + x[a - f:a] * np.sqrt(w) if fit < .5 else x[a + P - f:a + P] * (1 - w) + x[a - f:a] * w; x = x[:a + P]
        cl = round(P * rate / 44100 / CH); ratio = cl * CH / P; ci = int(np.ceil((a - beg) * ratio / CH)); start = a - ci * CH / ratio; x = np.concatenate([np.zeros(max(0, -int(start)), np.float32), x[max(0, int(start)):]]); total = ci + cl; when.append(f'{n} {start / 44100:.6f} {ratio * 44100:.4f} {ci} {total} {17 if n in WHOLE else 30}'); info = f'loop {P / 44100:.3f} s from {a / 44100:.1f} s, waves alike {fit:.2f}'
    else:
        x = x[beg:min(on[-1] + 4000, int(LENGTH[n] * 44100) if n in LENGTH else 1 << 40)]; ratio = rate / 44100; total = int(np.ceil(len(x) * ratio / CH)); ci = -1; info = 'once'
    y = resample(x, ratio, .46 * min(1, rate / 44100)); y = np.concatenate([y, np.zeros(max(0, total * CH - len(y)), np.float32)])[:total * CH]
    LOUD = LOUDER.get(n, ALL); quiet = y
    while True:                       # music: as loud as it may be, but its drums must not be held down for more than two fifths of the time
        y, more, held = louder(quiet, rate, ci * CH if ci >= 0 else -1)
        if ci < 0 or held <= 40 or LOUD <= 2: break
        LOUD -= 1
    if n in BRIGHT: y, less = stored(y, BRIGHT[n], ci * CH if ci >= 0 else -1, rate, (25500 if tight else 31500) * VOICES / .9); more += f', treble raised, less of it {less:.0f} % of the time'          # (after louder: what counts there is how it leaves the chip)
    info += ', ' + more
    np.clip(np.round(y * .9 / VOICES), -32000, 32000).astype('<i2').tofile(tmp + '/a'); r = subprocess.run([tmp + ('/whole' if n in WHOLE else '/stream'), tmp + '/a', str(ci * CH // 16 if ci >= 0 else -1), tmp + '/b'], capture_output=True, text=True, check=True).stdout.split()
    d = np.frombuffer(open(tmp + '/b', 'rb').read(), np.uint8).reshape(-1, 51, 3); blob += np.concatenate([d[:, :, :2].reshape(len(d), -1), d[:, :, 2]], 1).tobytes(); total += 14 * tight; ci += 14 * (tight and ci >= 0); lines.append(f'{n} {first} {first + ci if ci >= 0 else -1} {total} {div + 128 * (n in WHOLE)}'); first += total
    print(f'{n}: {total * CH / rate:.1f} s at {rate:.0f}, {total * 153 / 1024:.0f} KB, {info}; noise of the compression {r[1]} dB below', flush=True)
os.makedirs(out, exist_ok=True); open(out + '/stream.bin', 'wb').write(blob); open(out + '/stream.txt', 'w').write('\n'.join(lines) + '\n'); open(out + '/timing.txt', 'w').write('# piece, second of the track where its first block begins, values per second of the track, chunk of the loop, chunks, blocks a chunk (tools/build_drums.py)\n' + '\n'.join(when) + '\n'); print(f'{first} chunks, {len(blob) / 1048576:.2f} MB = {-(-first // 214)} banks')
