#!/usr/bin/env bash
# finish.sh BOOK PIECE OUT   after drumplay.py, in the work folder: the recording without its drums, its stream (beginning and loop as with the drums), and everything tools/build_drums.py (BOOK 1) or build_drums2.py (2) needs -> OUT/PIECE (see make_drums.sh)
set -e; export D=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}; book=$1; n=$2; O=$3/$n; rm -rf "${O:?}.new"; mkdir -p "$O.new/m" "$O.new/s"; O=$O.new; cp tmp$n/ram.bin tmp$n/d.txt "$O/"
python3 - $n "$O" <<'P'
import os, struct, sys, numpy as np
n, O = int(sys.argv[1]), sys.argv[2]
def wav(f): d = open(f, 'rb').read(); i = d.index(b'fmt ') + 8; k, ch, sr = struct.unpack('<HHI', d[i:i + 8]); j = d.index(b'data') + 8; t = '<f4' if k == 3 else '<i2'; w = np.dtype(t).itemsize * ch; return np.frombuffer(d[j:j + (len(d) - j) // w * w], t).astype(float).reshape(-1, ch) / (1 if k == 3 else 32768)
raw = np.fromfile(os.environ['YS_HOME'] + f'/msu/ys-snes-{n}.pcm', np.uint8); x = np.frombuffer(raw[8:].tobytes(), '<i2').reshape(-1, 2).astype(float) / 32768; D = np.fromfile(f'tmp{n}/drums.s16', '<i2').reshape(-1, 2).astype(float).mean(1) / 32768
D = np.interp(np.arange(int(len(D) * 44100 / 32000)) * 32000 / 44100, np.arange(len(D)), D); st = wav(f'sep/t{n}_drums.wav').mean(1); m = min(len(D), len(st)); D, st = D[:m], st[:m]; c80 = min(m, 80 * 44100); L = 1 << (2 * c80 - 1).bit_length()
def low(q): F = np.fft.rfft(q[:c80]); F[int(3000 * c80 / 44100):] = 0; return np.fft.irfft(F, c80)          # how strong: by the drums' lower part (the hi-hats of soft.py are like the CD's, not the same waves: by them it would come out too weak), from 80 s
u, v = low(st), low(D); c = np.fft.irfft(np.fft.rfft(u, L) * np.conj(np.fft.rfft(v, L)), L); k = int(np.argmax(np.concatenate([c[-300:], c[:300]]))) - 300; v = np.roll(v, k); D = np.roll(D, k); g = float((v * u).sum() / (v * v).sum()); mix = x[:m].mean(1); res = mix - g * D; like = float((v * u).sum() / np.sqrt((v * v).sum() * (u * u).sum()))
y = np.repeat(x.mean(1)[:, None], 2, 1); y[:m] = res[:, None]; open(f'{O}/m/ys-snes-{n}.pcm', 'wb').write(raw[:8].tobytes() + (np.clip(y, -1, 1) * 32767).astype('<i2').tobytes()); open(f'{O}/mg.txt', 'w').write(f'{k} {g} {like}')
print(f'  the chip\'s drums against the separated ones, below 3 kHz: alike {like:.2f}, strength {g:.2f}, {k / 44.1:+.1f} ms')
P
YS_BOOK=$book YS_CUT=$YS_HOME/msu YS_ONLY=$n python3 $D/tools/build_stream.py "$O/m" "$O/s" > "$O/s/out.txt" 2> "$O/s/err.txt" || { tail -3 "$O/s/err.txt"; exit 1; }
cp "$O/s/stream.bin" "$O/s/stream.txt" "$O/"; tail -1 "$O/s/timing.txt" > "$O/timing.txt"; awk 'END {print $5}' "$O/stream.txt" > "$O/div.txt"
python3 - $book "$O" <<'P'
import re, sys
book, O = sys.argv[1:]; k, g, _ = open(O + '/mg.txt').read().split(); loud = float(re.search(r', ([+-][\d.]+) dB \(', open(O + '/s/out.txt').read())[1])
g = float(g) if book == '1' else max(float(g), .80); L = .70 * 93 / (g * 10 ** (loud / 20) * .9 / 1.5 * 93 / 128 * .969); L = min(L, 124); open(O + '/meta.txt', 'w').write(f'0 {k} {round(L)}\n'); print(f'  the recording without them: loudness {loud:+.1f} dB, played at level {L:.0f}')
P
rm -rf "${O:?}/m" "${O:?}/s"; rm -f "$O/mg.txt"; [ -e "$3/$n" ] && { echo "$3/$n is there already"; exit 1; }; mv "$O" "$3/$n"
