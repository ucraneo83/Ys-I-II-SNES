"""introdo.py PIECE A G SOUND:SRC:VOLUME:VOICE ...   (Linux) the strokes of intro_N.npz before those of ~/ys/drums/N (kept as d0.txt, without0.pcm): d.txt from the track's beginning on, and the recording with them taken out there too.
SOUND = number in intro_N.npz, SRC = the sample in ram.bin, VOLUME at strength 1"""
import os, shutil, subprocess, sys, numpy as np
n, a, g = int(sys.argv[1]), float(sys.argv[2]), float(sys.argv[3]); M = {int(q[0]): tuple(map(int, q[1:])) for q in (x.split(':') for x in sys.argv[4:])}; N = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + '/work/drums'; O = os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + f'/drums/{n}/'); os.chdir(O)
for x, y in (('d.txt', 'd0.txt'), ('without.pcm', 'without0.pcm'), ('meta.txt', 'meta0.txt')):
    if not os.path.exists(y): shutil.copy(x, y)
Z = np.load(f'{N}/intro_{n}.npz'); _, moved, vol = open('meta0.txt').read().split(); old = [tuple(map(int, l.split())) for l in open('d0.txt')]; pitch = {}; reg = {}
for t, r, v in old:
    reg[r] = v
    if r == 0x4C and v and t > 40: c = v.bit_length() - 1; pitch[reg[c * 16 + 4]] = (reg[c * 16 + 2], reg[c * 16 + 3])
S = []
for k, p, s in sorted(zip(Z['k'].tolist(), Z['p'].tolist(), Z['g'].tolist()), key=lambda t: -t[2]):          # one stroke in one place: the strongest
    if k in M and all(k != q[0] or abs(p - q[1]) > 3000 for q in S): S.append((k, p, s))
BOTH = float(os.environ.get('BOTH', '1')); S = [(k, p, g_ * BOTH if k == 1 and any(q[0] == 0 and abs(q[1] - p) < 2500 for q in S) else g_) for k, p, g_ in S]          # BOTH: the bass drum where the snare falls on it: the snare's sound has some of it in it
ev = []; shift = round((a - 2) * 32000)
for k, p, s in S:
    src, v0, v = M[k]; i = round(p / 44100 * 32000); v0 = min(127, round(v0 * s)); ev += [(i - 40, 1, 0x5C, 1 << v), (i - 25, 2, 0x5C, 0)] + [(i - 20, 3, v * 16 + r, x) for r, x in ((0, v0), (1, v0), (2, pitch[src][0]), (3, pitch[src][1]), (4, src), (5, 0), (6, 0), (7, 127))] + [(i, 4, 0x4C, 1 << v)]
ev.sort(); head = [q for q in old if q[0] <= 0]; body = [q for q in old if q[0] > 0]; new = head + [(t, r, v) for t, _, r, v in ev]
open('i.txt', 'w').write(''.join('%d %d %d\n' % q for q in new)); subprocess.run([os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/notes2/dspplay'), 'ram.bin', 'i.txt', str(int(a + 2)), 'i.s16'], check=True)
open('d.txt', 'w').write(''.join('%d %d %d\n' % q for q in new + [(t + shift, r, v) for t, r, v in body])); open('meta.txt', 'w').write(f'0 {moved} {vol}\n')
D = np.fromfile('i.s16', '<i2').reshape(-1, 2).astype(float).mean(1) / 32768; D = np.interp(np.arange(int(len(D) * 44100 / 32000)) * 32000 / 44100, np.arange(len(D)), D); D = np.roll(D, int(moved)); raw = np.fromfile('without0.pcm', np.uint8); x = np.frombuffer(raw[8:].tobytes(), '<i2').reshape(-1, 2).astype(float); y = x.copy(); y[:len(D)] -= g * D[:, None] * 32768
open('without.pcm', 'wb').write(raw[:8].tobytes() + np.clip(np.round(y), -32768, 32767).astype('<i2').tobytes()); q = int((a - 2) * 44100); e = lambda z: np.sqrt((z[:q].mean(1) ** 2).mean()); hf = lambda z: np.sqrt(np.mean(np.diff(z[:q].mean(1), 3) ** 2))
print(f'piece {n}: {len(S)} strokes before the excerpt; the recording there: level {e(x):.0f} -> {e(y):.0f}, its treble {hf(x):.0f} -> {hf(y):.0f} (less = the drums are really gone)')
os.makedirs('m', exist_ok=True); os.path.lexists(f'm/ys-snes-{n}.pcm') and os.remove(f'm/ys-snes-{n}.pcm'); os.symlink(O + 'without.pcm', f'm/ys-snes-{n}.pcm'); r = subprocess.run(['python3', os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + '/tools/build_stream.py', 'm', 's'], env={**os.environ, 'YS_ONLY': str(n)}, capture_output=True, text=True); print(r.stdout[:230], r.stderr[-300:]); shutil.copy('s/stream.bin', 'stream.bin'); open('timing.txt', 'w').write([l for l in open('s/timing.txt') if l[0] != '#'][0])
