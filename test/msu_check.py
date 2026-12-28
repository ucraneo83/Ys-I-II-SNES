#!/usr/bin/env python3
"""msu_check.py ROM VARS PACK_DIR NAME WORK_DIR [SCENES]   (YS_BOOK=1|2) the optional soundtrack in Snes9x, with the game's own code: the opening, then every scene. Two pieces have no file: they have to come from the
cartridge, everything else from its file, in stereo; compared with the files wave by wave"""
import ctypes as C, glob, os, shutil, sys, numpy as np
rom, vars_, pack, name, work = sys.argv[1:6]; N = int(sys.argv[6]) if len(sys.argv) > 6 else 57; BOOK = int(os.environ.get('YS_BOOK', '1')); V = {l.split()[0]: int(l.split()[1]) for l in open(vars_)}
shutil.rmtree(work, ignore_errors=True); os.makedirs(work); shutil.copy(rom, f'{work}/{name}.sfc'); [os.symlink(os.path.abspath(f), f'{work}/{os.path.basename(f)}') for f in glob.glob(f'{pack}/{glob.escape(name)}*')]
gone = {1: [5, 18], 2: [9, 13]}[BOOK]; [os.remove(f'{work}/{name}-{n}.pcm') for n in gone]
sys.argv = ['x', f'{work}/{name}.sfc', work, '1']; src = open(os.path.dirname(os.path.abspath(__file__)) + '/snes9x_run.py').read(); exec(src[:src.index('def run(n):')]); R = av.rate; bad = 0; DIV = {int(l.split()[0]): int(l.split()[4]) & 127 for l in open(os.path.join(os.environ.get('YS_HOME', os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '')), 'stream2' if BOOK == 2 else 'stream', 'stream.txt'))}; held = set(); mark = [0]
core.retro_set_input_state(cb(C.c_int16, (C.c_uint,) * 4, lambda port, dev, idx, i: int(port == 0 and i in held)))
def run(n):
    for _ in range(n): (ram.__setitem__(0x1FFF4, 0xA5) if mark[0] else None); core.retro_run()
def tap(b, after): held.add(b); run(5); held.discard(b); run(after)
def say(t, ok, x=''):
    global bad; bad += not ok; print(f'{t}: {"right" if ok else "WRONG"}{x}', flush=True)
def alike(s, n, R=R):                 # the recording against the piece's file: best place, how alike (below 3000 Hz), and the difference of the two sides (stereo)
    q = np.fromfile(f'{pack}/{name}-{n}.pcm', '<i2', offset=8).reshape(-1, 2).astype(float); L = 1 << (23 if len(q) < 7000000 else 24); f = np.fft.rfftfreq(L, 1 / 44100); k = len(s) * 44100 / R; t = np.arange(int(k)) * R / 44100; w = np.stack([np.interp(t, np.arange(len(s)), s[:, c]) for c in (0, 1)], 1); m, o = w.mean(1), q.mean(1); lo = (f > 60) & (f < 3000)
    M, O = (np.fft.rfft(z, L) * lo for z in (m, o)); m2, o2 = np.fft.irfft(M)[:len(m)], np.fft.irfft(O)[:len(o)]; c = np.fft.irfft(O * np.conj(M))[:max(1, len(o) - len(m))]; e = np.concatenate([[0], np.cumsum(o2 ** 2)]); c = c / np.sqrt((m2 ** 2).sum() * np.maximum(e[len(m):len(m) + len(c)] - e[:len(c)], 1)); i = int(c.argmax()); return float(c[i]), i / 44100, float(np.sqrt(((w[:, 0] - w[:, 1]) ** 2).mean()) / (np.sqrt((w ** 2).mean()) + 1))
say('the game sees the MSU-1', ram[0x1B52] == 1) if (run(200) or True) else None
sound.clear(); run(60 * 26); n = ram[0x1B53]; s = np.concatenate(sound).reshape(-1, 2).astype(float)[-int(R * 6):]; a = alike(s, 21); say(f'opening, piece {n}', n == 21 and a[0] > .8, f', like the file {a[0]:.2f}, at {a[1]:.1f} s, sides differ {a[2]:.2f}')
mark[0] = 1; seen = {}
for k in range(N):               # every scene as the first one (a switch of the tests, as in port/start1.lua)
    core.retro_reset()
    for f in range(40): ram[V['start']] = k + 1; ram[V['start'] + 1] = 0; run(1)
    run(420); n = ram[0x1B53] & 0x7F
    if not n or n in seen or not os.path.exists(f'{pack}/{name}-{n}.pcm'): continue
    sound.clear(); run(60 * 5); s = np.concatenate(sound).reshape(-1, 2).astype(float)
    if ram[0x1B53] & 0x7F != n: continue
    seen[n] = 1; cart = ram[0x1B7B] == 1; H = int(R / 2); r2 = 32000 * (16384 / DIV[n]) / (16384 // DIV[n]); a = alike(s, n) if not cart else sorted(alike(s[i:i + H], n, r2) for i in range(0, len(s) - H, H))[4]          # (from the cartridge: half a second at a time, its loop is a hair longer or shorter)
    ok = (a[0] > .7 or a[0] > .3 and 5 < a[1] < 6.6) and cart == (n in gone) and (a[2] < .02) == cart; say(f'scene {k}, piece {n} from the {"cartridge" if cart else "file"}', ok, f', like the file {a[0]:.2f}, at {a[1]:.1f} s, sides differ {a[2]:.2f}')
# the repeat: a short piece goes over its end
n, k = {1: (4, 3), 2: (11, 11)}[BOOK]; core.retro_reset()
for f in range(40): ram[V['start']] = k + 1; ram[V['start'] + 1] = 0; run(1)
run(420); q = open(f'{pack}/{name}-{n}.pcm', 'rb').read(8); a0 = int.from_bytes(q[4:], 'little') / 44100; end = (os.path.getsize(f'{pack}/{name}-{n}.pcm') - 8) / 4 / 44100; sound.clear(); run(int(60.1 * (end + 6)) - 420); s = np.concatenate(sound).reshape(-1, 2).astype(float); e = np.abs(s).max(1); H = int(R / 20); low = min(e[i:i + H].max() for i in range(0, len(e) - H, H)); a = alike(s[-int(R * 4):], n)
say(f'piece {n} over its end', a[0] > .5 and a0 < a[1] < a0 + 12 and low > 50, f', then at {a[1]:.1f} s of the file (it repeats from {a0:.1f} s), like it {a[0]:.2f}, quietest twentieth of a second {low:.0f}')
print('pieces heard:', sorted(seen), '| without a file:', gone); sys.exit(bad > 0)
