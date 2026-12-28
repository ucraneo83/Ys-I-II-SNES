#!/usr/bin/env python3
"""bell.py ROM   Ys II in Snes9x: the bell of the belfry, beside the music, against the disc's own sample"""
import ctypes as C, os, re, sys, subprocess
import numpy as np
D = os.path.dirname(os.path.abspath(__file__)); rom = sys.argv[1]; sys.argv = [sys.argv[0], rom, '/tmp/bell']; exec(open(D + '/snes9x_run.py').read().split('def bands')[0])
hold = [0]; core.retro_set_input_state(cb(C.c_int16, (C.c_uint,) * 4, lambda port, dev, idx, i: int(port == 0 and i == 3 and hold[0]))); run(300); hold[0] = 0; run(6); hold[0] = 0; run(260)
for k in range(8): ram[0x5E0 + k] = 0x80
ram[0x5FB] = (ram[0x5FB] + 1) & 7; run(20); T = [int(x) for x in re.search(r'SNDAREA:\s*\.db ([\d, ]+)', open(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/ii/build/sndarea.inc')).read())[1].split(',')]; ram[0x21E] = T[(0x46 - 0x34) // 2] + 1; run(240)
def ring(music):
    if music: ram[0x1B53] = 10; ram[0x1B5B] = 3; ram[0x1B5C] = 0; ram[0x1B5A] = 1; run(200)
    sound.clear(); n = (ram[0x5FB] + 1) & 7; ram[0x5E0 + n] = 0x8D; ram[0x5FB] = n; run(330); return np.concatenate(sound).reshape(-1, 2).astype(float).mean(1)
a = ring(0); src = open(D + '/../tools/snd_sets.py').read(); f = src[src.index('def bell(s):'):src.index('    g = 30000')]; ns = dict(os=os, sys=sys, D=D + '/..'); exec(f.replace('def bell(s):', 'def bell():') + '    return x\n', ns); x = np.array(ns['bell']()) * .9 * 124 / 128
r = 32000; w = np.interp(np.arange(int(len(x) * 4)) / 4, np.arange(len(x)), x); N = 1 << 19; c = np.fft.irfft(np.fft.rfft(a, N) * np.conj(np.fft.rfft(w, N)))[:len(a) - len(w)]; k = int(c.argmax()); q = a[k:k + len(w)]
print(f'the bell comes {k / r * 60:.1f} pictures after it is asked for, waves alike {(q * w).sum() / np.sqrt((q * q).sum() * (w * w).sum()):.3f}, level {20 * np.log10(np.sqrt((q * q).mean() / (w * w).mean())):+.1f} dB against the console, still there after its end: {np.abs(a[k + len(w) + 800:]).max():.0f}')
b = ring(1); print(f'beside the music: loudness {np.sqrt((b ** 2).mean()):.0f}, chunks sent again {ram[0x1B74]}')
