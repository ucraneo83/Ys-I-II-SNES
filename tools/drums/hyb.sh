#!/usr/bin/env bash
# hyb.sh PIECE NAME [OLD]   the recording without its drums, streamed as the game does it, with the chip's drums; sample: CD, today, with drums (from the loop on)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
NR=$1; NAME=$2; export NR NAME PYTHONPATH=$YSD/tools/drums
N=$YSD/work/drums; B=$YS_HOME/notes2; cd $B; [ -x dspstream ] || { echo 'build dspstream first (mkdsp.sh)'; exit 1; }
mkdir -p msuR sR$NR msuR$NR; python3 - $N <<'P'
import sys, os, numpy as np
N = sys.argv[1]; rs = lambda x, a, b: np.interp(np.arange(int(len(x) * b / a)) * a / b, np.arange(len(x)), x)
def lp(x, sr, f): F = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / sr); F[q > f] = 0; return np.fft.irfft(F, len(x))
def wav(f):
    import struct; d = open(f, 'rb').read(); i = d.index(b'fmt ') + 8; k, ch, sr = struct.unpack('<HHI', d[i:i + 8]); j = d.index(b'data') + 8; t = '<f4' if k == 3 else '<i2'; w = np.dtype(t).itemsize * ch; x = np.frombuffer(d[j:j + (len(d) - j) // w * w], t).astype(float).reshape(-1, ch); return x if k == 3 else x / 32768
from pieces import P
n = int(os.environ['NR'])
for n, a in ((n, P[n][0]),):
    raw = np.fromfile((f'{os.environ['YS_HOME']}/msu/ys-snes-{n}.pcm'), np.uint8); x = np.frombuffer(raw[8:].tobytes(), '<i2').reshape(-1, 2).astype(float) / 32768; D = np.fromfile(f'{N}/tmp{n}/drums.s16', '<i2').reshape(-1, 2).astype(float).mean(1) / 32768; D = rs(D, 32000, 44100); st = wav(f'{N}/sep/t{n}_drums.wav').mean(1); m = min(len(D), len(st)); D = D[:m]; st = st[:m]
    L = 1 << 22; c = np.fft.irfft(np.fft.rfft(st, L) * np.conj(np.fft.rfft(D, L)), L); k = int(np.argmax(np.concatenate([c[-300:], c[:300]]))) - 300; D = np.roll(D, k); g = float((D * st).sum() / (D * D).sum()); open(f'moved{n}.txt', 'w').write(str(k)); i0 = int((a - 2) * 44100); mix = x[i0:i0 + m].mean(1); res = mix - g * D
    hi = lambda q: float(np.sqrt((( q - lp(q, 44100, 4650)) ** 2).mean())); print(f'piece {n}: drums moved by {k} values, strength {g:.2f}; level {np.sqrt((mix**2).mean()):.3f} -> without drums {np.sqrt((res**2).mean()):.3f}, highest tenth of a per mille {np.percentile(np.abs(mix), 99.99):.2f} -> {np.percentile(np.abs(res), 99.99):.2f}; above 4650 Hz: all {hi(mix):.4f}, drums of the chip {hi(g * D):.4f}, left {hi(res):.4f}')
    y = np.repeat(x.mean(1)[:, None], 2, 1); y[i0:i0 + m] = res[:, None]; open(f'msuR{n}/ys-snes-{n}.pcm', 'wb').write(raw[:8].tobytes() + (np.clip(y, -1, 1) * 32767).astype('<i2').tobytes()); np.save(f'drum{n}.npy', np.stack([D, np.full(m, g)]).astype(np.float32))
P
for q in "msuR$NR sR$NR"; do set -- $q; YS_CUT=$YS_HOME/msu YS_ONLY="$NR" timeout 50 python3 $YSD/tools/build_stream.py $1 $2 2>/dev/null | cut -c1-260; done
cd $YS_HOME/notes2; python3 - $YSD/work/drums ${OLD:-$YS_HOME/test/rec/build} <<'P'
import sys, os, subprocess, wave, struct, numpy as np; from pieces import P; NR = int(os.environ['NR']); A_, L_, S_, PH_ = P[NR]
N, T = sys.argv[1:]; Q = {int(l.split()[0]): list(map(int, l.split())) for l in open(f'sR{NR}/stream.txt')}; blob = np.fromfile(f'sR{NR}/stream.bin', np.uint8); jobs = []
for n, a in ((NR, A_),):
    _, first, _, cnt, _ = Q[n]; d = blob[first * 153:(first + cnt) * 153].reshape(-1, 153); y = np.empty((len(d), 51, 3), np.uint8); y[:, :, :2] = d[:, :102].reshape(-1, 51, 2); y[:, :, 2] = d[:, 102:]; b = y.reshape(-1, 9).copy(); b[:, 0] &= 0xFC; b.tofile(f's{n}.brr'); rate = 128000 / 11; p = round(rate / 32000 * 4096); ram = bytearray(65536); ram[0x300:0x304] = bytes([0, 0x40, 0, 0x40]); open(f's{n}.ram', 'wb').write(ram)
    ev = [(0, 0x6C, 0x20), (0, 0x5D, 3), (0, 0x0C, 127), (0, 0x1C, 127)] + [(0, v * 16 + r, x) for v, l in ((6, 62), (7, 31)) for r, x in ((0, l), (1, l), (2, p & 255), (3, p >> 8), (4, 0), (5, 0), (7, 127))] + [(20, 0x4C, 0xC0)]; open(f's{n}.txt', 'w').write('\n'.join('%d %d %d' % e for e in ev) + '\n'); jobs.append(subprocess.Popen(['./dspstream', f's{n}.ram', f's{n}.txt', str(int(A_ + PH_ + 35)), f's{n}.s16', f's{n}.brr', str(p / 4096 * 32000)]))
[j.wait() for j in jobs]
rs = lambda x, r0, r1: np.interp(np.arange(int(len(x) * r1 / r0)) * r0 / r1, np.arange(len(x)), x)
def wav(f):
    d = open(f, 'rb').read(); i = d.index(b'fmt ') + 8; k, ch, sr = struct.unpack('<HHI', d[i:i + 8]); j = d.index(b'data') + 8; w = 2 * ch; return np.frombuffer(d[j:j + (len(d) - j) // w * w], '<i2').astype(float).reshape(-1, ch) / 32768, sr
for n, a, ph, name in ((NR, A_, PH_, os.environ['NAME']),):
    s = np.fromfile(f's{n}.s16', '<i2').reshape(-1, 2)[:, 0].astype(float) / 32768; s = rs(s, 32000, 44100); r = np.fromfile(f'msuR{NR}/ys-snes-{n}.pcm', '<i2', offset=8).reshape(-1, 2)[:, 0].astype(float) / 32768; mix = np.fromfile((f'{os.environ['YS_HOME']}/msu/ys-snes-{n}.pcm'), '<i2', offset=8).reshape(-1, 2).astype(float) / 32768
    t0 = a + ph; i = int(t0 * 44100); D = 30; m = D * 44100; ref = r[i:i + m]; L = 1 << 22; F_ = np.fft.rfft(s, L); lag = []
    for u in np.arange(0, 29, 2.):                                     # where does every two seconds of it lie in what the chip played? a straight line: the chip's own speed
        h = ref[int(u * 44100):int((u + 1.5) * 44100)]; c = np.fft.irfft(F_ * np.conj(np.fft.rfft(h, L)), L)[:len(s)]; lag.append((u * 44100, int(np.argmax(c))))
    lag = np.array(lag, float); e = lag[:, 1] - lag[:, 0]; ok = np.abs(e - np.median(e)) < 1500; z = np.polyfit(lag[ok, 0], lag[ok, 1], 1); print(f'   chip against the CD: speed {z[0]:.5f}, {ok.sum()} of {len(ok)} pieces on the line, off by at most {np.abs(np.polyval(z, lag[ok, 0]) - lag[ok, 1]).max():.0f} values'); LOW = lambda x, f=1500: np.fft.irfft(np.fft.rfft(x) * (np.fft.rfftfreq(len(x), 1 / 44100) < f), len(x)); X_ = np.arange(len(s)); W_ = np.arange(m); R_ = LOW(ref); best = max((float(np.corrcoef(LOW(np.interp(z[0] * (1 + w) * W_ + z[1] + v, X_, s))[::5], R_[::5])[0, 1]), v, w) for w in (0, -4e-5, 4e-5) for v in range(-40, 41, 5)); best = max((float(np.corrcoef(LOW(np.interp(z[0] * (1 + w) * W_ + z[1] + v, X_, s))[::5], R_[::5])[0, 1]), v, w) for w in (best[2] - 2e-5, best[2], best[2] + 2e-5) for v in range(best[1] - 4, best[1] + 5, 2)); print('   fine: moved by', best[1], 'values, speed', f'{best[2]:+.5f}', 'below 1500 Hz like the source %.2f' % best[0]); q = np.interp(z[0] * (1 + best[2]) * W_ + z[1] + best[1], X_, s); g = float(np.sqrt((LOW(q) ** 2).mean() / (LOW(ref) ** 2).mean())); like = float((q * ref).sum() / np.sqrt((q * q).sum() * (ref * ref).sum())); drum, gd = np.load(f'drum{n}.npy'); j = int((2 + ph) * 44100); dr = drum[j:j + m] * gd[0]; new = q / g + dr
    print(f'   LEVEL of the stream in the game: {93 / gd[0] / g:.1f}'); open(f'level{NR}.txt', 'w').write(f'{93 / gd[0] / g:.0f}')
    o, sr = wav(f'{T}/snes9x_{n}.wav'); o = o[:, 0]; o = rs(o, sr, 44100); full = mix[i:i + m].mean(1); c = np.fft.irfft(np.fft.rfft(o, L) * np.conj(np.fft.rfft(full[:20 * 44100], L)), L); k2 = int(np.argmax(c[:len(o) - 21 * 44100])); old = o[k2:k2 + m]
    F = np.fft.rfftfreq(m, 1 / 44100); band = lambda x: [round(10 * np.log10((np.abs(np.fft.rfft(x[:len(full)], m)) ** 2)[(F >= u) & (F < v)].sum() / (np.abs(np.fft.rfft(full[:len(x)], m)) ** 2)[(F >= u) & (F < v)].sum()), 1) for u, v in ((40, 200), (200, 1000), (1000, 4000), (4000, 8000), (8000, 14000))]
    norm = lambda x: x * np.sqrt((full ** 2).mean() / (x ** 2).mean()); crest = lambda x: round(float(20 * np.log10(np.percentile(np.abs(x), 99.95) / np.sqrt((x ** 2).mean()))), 1)
    print(f'{name}: stream like its source {like:.2f}; against the CD by band (40, 200, 1000, 4000, 8000 Hz on): today {band(norm(old))}, drum idea {band(norm(new))} dB; force of the strokes over the rest: CD {crest(full)}, today {crest(old)}, drum idea {crest(new)} dB')
    V = [mix[i:i + m], np.stack([old] * 2, 1), np.stack([new] * 2, 1)]; out = []
    for v in V: v = v * .10 / np.sqrt((v ** 2).mean()); v = np.where(np.abs(v) > .8, np.sign(v) * (.8 + .2 * np.tanh((np.abs(v) - .8) / .2)), v); e = np.minimum(1, np.minimum(np.arange(len(v)), len(v) - 1 - np.arange(len(v))) / 6000); out += [v * e[:, None], np.zeros((44100, 2))]
    y = np.concatenate(out); w = wave.open(f'/tmp/ys_m{NR}.wav', 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(44100); w.writeframes((np.clip(y, -1, 1) * 32767).astype('<i2').tobytes()); w.close(); subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', f'/tmp/ys_m{NR}.wav', '-b:a', '192k', f'{N}/for you/{name} - CD, today, with drums.mp3'], check=True); print('   starts at', [round(float(z), 1) for z in np.cumsum([0] + [len(v) / 44100 + 1 for v in V])[:3]], 's')
P
