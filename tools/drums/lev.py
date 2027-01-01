# how loud is the music in the game today, and what would the approved mix need? (Snes9x recording; stream of the sample; drums of the sample)
import os, struct, numpy as np
H = os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + ''); N = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + '/work/drums'
def wav(f):
    d = open(f, 'rb').read(); i = d.index(b'fmt ') + 8; k, ch, sr = struct.unpack('<HHI', d[i:i + 8]); j = d.index(b'data') + 8; return np.frombuffer(d[j:j + (len(d) - j) // (2 * ch) * 2 * ch], '<i2').astype(float).reshape(-1, ch) / 32768, sr
db = lambda x: 20 * np.log10(x + 1e-9)
for n in (3, 5):
    o, sr = wav(f'{H}/test/s9long/snes9x_{n}.wav'); o = o[int(12 * sr):int(42 * sr), 0]; cd = np.fromfile(f'{H}/msu/ys-snes-{n}.pcm', '<i2', offset=8).reshape(-1, 2)[int(12 * 44100):int(42 * 44100)].astype(float).mean(1) / 32768
    print(f'piece {n}: CD {db(np.sqrt((cd**2).mean())):.1f} dB, highest {np.abs(cd).max():.2f}; game today {db(np.sqrt((o**2).mean())):.1f} dB, highest {np.abs(o).max():.2f}, at the limit {(np.abs(o) > .97).mean() * 100:.3f} %')
Q = [l.split() for l in open(f'{H}/notes2/sR/stream.txt')]; n = 3; s = np.fromfile(f'{H}/notes2/s3.s16', '<i2').reshape(-1, 2)[:, 0].astype(float) / 32768 if os.path.exists(f'{H}/notes2/s3.s16') else None
if s is not None: print('stream of the sample at volume 62+31:', f'{db(np.sqrt((s[32000*12:32000*42]**2).mean())):.1f} dB, highest {np.abs(s).max():.2f}')
D = np.fromfile(f'{N}/tmp3/drums.s16', '<i2').reshape(-1, 2).astype(float).mean(1) / 32768; print(f'drums as rendered: {db(np.sqrt((D**2).mean())):.1f} dB, highest {np.abs(D).max():.2f}')
r = np.fromfile(f'{H}/notes2/msuR/ys-snes-3.pcm', '<i2', offset=8).reshape(-1, 2)[int(12 * 44100):int(42 * 44100), 0].astype(float) / 32768; print(f'recording without drums: {db(np.sqrt((r**2).mean())):.1f} dB')
v = [int(l.split()[2]) for l in open(f'{N}/tmp3/d.txt') if int(l.split()[1]) in (0, 16, 32) and int(l.split()[0]) > 10]; print('volumes of the strokes in the sample: highest', max(v), ', tenths', np.percentile(v, [50, 80, 90, 95]).tolist())
