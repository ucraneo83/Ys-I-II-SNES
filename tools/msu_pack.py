#!/usr/bin/env python3
"""msu_pack.py MSU_DIR OUT_DIR "ROM NAME" [PIECE ...]   (YS_BOOK=1|2) the optional soundtrack for an MSU-1: the CD's own recordings in stereo, for beside the ROM. MSU_DIR: the tracks as build_msu.py takes them from the user's disc.
OUT_DIR/ROM NAME.msu (a mark, no sound in it) and ROM NAME-N.pcm. Music repeats without a gap, from the same places as on the cartridge (build_stream.py), and is as loud as there. A piece without a file comes from the cartridge."""
import os, re, struct, sys, numpy as np
src, out, name = sys.argv[1:4]; want = set(map(int, sys.argv[4:])); T = os.path.dirname(os.path.abspath(__file__)); s = open(T + '/build_stream.py').read(); ns = dict(np=np, os=os)
exec(s[s.index('# piece: from where'):s.index("if os.environ.get('YS_ONLY')")], ns); exec(s[s.index('def finetune('):s.index('LOUD = float')], ns); LOOP, ONCE, LENGTH, TWO = (ns[k] for k in ('LOOP', 'ONCE', 'LENGTH', 'TWO'))
def louder(x, most):              # up to so many dB more, as long as the peaks (drums) are not held down for more than a quarter of the time; none goes over full scale
    p = np.abs(x).max(1).astype(np.float32); h = 132; m = len(p) // 44; q = p[:m * 44].reshape(-1, 44).max(1)          # in steps of a thousandth of a second
    for db in np.arange(most, -.1, -1):
        w = np.minimum(1, 32000 / np.maximum(q * 10 ** (db / 20), 1)); w = np.lib.stride_tricks.sliding_window_view(np.pad(w, 3, constant_values=1), 7).min(1); g = np.empty(m); e = 1.; k = 1 - np.exp(-1 / 120)
        for i, v in enumerate(w.tolist()): e = min(v, e + (1 - e) * k); g[i] = e
        if (g < .97).mean() <= .25: break
    c = np.interp(np.arange(len(p)), np.arange(m) * 44 + 22, np.convolve(np.pad(g, 1, mode='edge'), np.ones(3) / 3, 'valid')); return np.clip(np.round(x * (10 ** (db / 20) * c)[:, None]), -32767, 32767).astype('<i2'), db, 100 * (g < .97).mean()
os.makedirs(out, exist_ok=True); open(f'{out}/{name}.msu', 'w').write('This file tells the game that the soundtrack is there. It holds no music: that is in the .pcm files beside it. Keep all of them in one folder with the ROM.\n');          # (not empty: some programs leave empty files out)
total = 0
for n in [*LOOP, *ONCE]:
    if want and n not in want: continue
    x = np.fromfile(f'{src}/ys-snes-{n}.pcm', '<i2', offset=8).reshape(-1, 2).astype(np.float32); m = x.mean(1); a = 0
    if n in LOOP:
        tries = [ns['finetune'](m, int((LOOP[n][0] + d) * 44100), round(LOOP[n][1] * 44100))[::-1] + (d,) for d in (np.arange(0, 9.6, .25) if TWO else np.arange(0, 6, .5))]; top = max(t[0] for t in tries); fit, P, d = next(t for t in tries if t[0] > top - .06)
        a = int((LOOP[n][0] + d) * 44100); f = 4410; w = np.linspace(0, 1, f)[:, None]; w0, w1 = (np.sqrt(1 - w), np.sqrt(w)) if fit < .5 else (1 - w, w); x[a + P - f:a + P] = x[a + P - f:a + P] * w0 + x[a - f:a] * w1; x = x[:a + P]
    else: on = np.flatnonzero(np.abs(m) > 60); x = x[:min(on[-1] + 4000, int(LENGTH.get(n, 1e6) * 44100))]
    if n in ((21, 24, 25, 26, 27) if TWO else (21, 22, 23, 28)): x = np.concatenate([np.zeros((11000, 2), np.float32), x])          # cutscenes: the cartridge's own sound needs a quarter of a second to begin, and the pictures reckon with that
    y, db, held = louder(x, 6 if n in LOOP else 3); open(f'{out}/{name}-{n}.pcm', 'wb').write(b'MSU1' + struct.pack('<I', a) + y.tobytes()); total += y.nbytes
    print(f'{n}: {len(y) / 44100:.1f} s, ' + (f'repeats from {a / 44100:.2f} s' if n in LOOP else 'once') + f', {db:+.0f} dB, held down {held:.0f} % of the time', flush=True)
print(f'{total / 1048576:.0f} MB')
