#!/usr/bin/env python3
"""long2.py ROM PIECE SECONDS [SWAP]   Ys II in Snes9x: a piece for a long time, over its loop; SWAP=1: every 5 seconds another set of sounds comes in and a sound is played. Prints chunks sent again, how often the two sides lost each other, silent places"""
import ctypes as C, os, sys
import numpy as np
sys.argv, (rom, n, sec, swap) = sys.argv[:1] + [sys.argv[1], '/tmp/long2'], (sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), len(sys.argv) > 4 and sys.argv[4] == '1')
src = open(os.path.dirname(os.path.abspath(__file__)) + '/snes9x_run.py').read().split('def bands')[0]; exec(src)
hold = [0]; core.retro_set_input_state(cb(C.c_int16, (C.c_uint,) * 4, lambda port, dev, idx, i: int(port == 0 and i == 3 and hold[0]))); run(300); hold[0] = 0; run(6); hold[0] = 0; run(260)          # START: past the opening, to the title menu
for k in range(8): ram[0x5E0 + k] = 0x80
ram[0x5FB] = (ram[0x5FB] + 1) & 7; run(30); ram[0x1B53] = n; ram[0x1B5B] = 3; ram[0x1B5C] = 0; ram[0x1B5A] = 1; run(60); sound.clear(); a, b = ram[0x1B74], ram[0x1B77]; k = 0; swaps = []
EVERY = int(os.environ.get('YS_EVERY', '300'))          # pictures from one change of the sounds to the next (in the game: from one area to another)
for t in range(sec * 60):
    if swap and t % EVERY == EVERY - 100: k = (k + 1) % 14; ram[0x21E] = k + 1; ram[0x21F] = k; swaps.append(t)          # (as SoundArea asks)
    if swap and t % EVERY == EVERY - 1 and ram[0x21E]: print(f"second {t / 60:.0f}: set {k} did not come ({ram[0x21F]}, still asked {ram[0x21E]})")
    core.retro_run()
s = np.concatenate(sound).reshape(-1, 2).astype(float).mean(1); H = int(av.rate // 10); e = np.sqrt((s[:len(s) // H * H].reshape(-1, H) ** 2).mean(1)); q = np.flatnonzero(e < 25)
print(f'piece {n}, {sec} s{", sets of sounds changing" if swap else ""}: sent again {(ram[0x1B74] - a) % 256}, lost each other {(ram[0x1B77] - b) % 256}, silent tenths of a second {len(q)} of {len(e)} {[round(x / 10, 1) for x in q[:12]]}, loudness {np.sqrt((s ** 2).mean()):.0f}')
