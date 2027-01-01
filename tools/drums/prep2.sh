#!/usr/bin/env bash
# prep2.sh PIECE ...   (Linux) a piece of Ys II, after drumplay.py: the recording without its drums, its packed stream (same beginning and loop as with them), everything build_drums2.py needs -> ~/ys/drums2/PIECE
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
D=$YSD; N=$D/work/drums; export PYTHONPATH=$D/tools/drums
for n in "$@"; do O=$YS_HOME/drums2/$n; mkdir -p $O/m $O/s; cp $N/tmp$n/ram.bin $N/tmp$n/d.txt $O/; python3 - $N $n $O <<'P'
import os, struct, sys, numpy as np
N, n, O = sys.argv[1], int(sys.argv[2]), sys.argv[3]
def wav(f): d = open(f, 'rb').read(); i = d.index(b'fmt ') + 8; k, ch, sr = struct.unpack('<HHI', d[i:i + 8]); j = d.index(b'data') + 8; w = np.dtype('<f4' if k == 3 else '<i2').itemsize * ch; return np.frombuffer(d[j:j + (len(d) - j) // w * w], '<f4' if k == 3 else '<i2').astype(float).reshape(-1, ch) / (1 if k == 3 else 32768)
raw = np.fromfile((f'{os.environ['YS_HOME']}/msu/ys-snes-{n}.pcm'), np.uint8); x = np.frombuffer(raw[8:].tobytes(), '<i2').reshape(-1, 2).astype(float) / 32768; D = np.fromfile(f'{N}/tmp{n}/drums.s16', '<i2').reshape(-1, 2).astype(float).mean(1) / 32768; D = np.interp(np.arange(int(len(D) * 44100 / 32000)) * 32000 / 44100, np.arange(len(D)), D); st = wav(f'{N}/sep/t{n}_drums.wav').mean(1); m = min(len(D), len(st)); D, st = D[:m], st[:m]
L = 1 << (2 * m - 1).bit_length(); c = np.fft.irfft(np.fft.rfft(st, L) * np.conj(np.fft.rfft(D, L)), L); k = int(np.argmax(np.concatenate([c[-300:], c[:300]]))) - 300; D = np.roll(D, k); g = float((D * st).sum() / (D * D).sum()); mix = x[:m].mean(1); res = mix - g * D
y = np.repeat(x.mean(1)[:, None], 2, 1); y[:m] = res[:, None]; open(f'{O}/m/ys-snes-{n}.pcm', 'wb').write(raw[:8].tobytes() + (np.clip(y, -1, 1) * 32767).astype('<i2').tobytes()); like = float((D * st).sum() / np.sqrt((D * D).sum() * (st * st).sum())); lv = max(g, .80); open(f'{O}/mg.txt', 'w').write(f'{k} {lv}'); print(f'piece {n}: drums moved by {k} values, strength {g:.2f}, alike {like:.2f}, for the level {lv:.2f}; level {np.sqrt((mix ** 2).mean()):.3f} -> without drums {np.sqrt((res ** 2).mean()):.3f}')
P
YS_BOOK=2 YS_CUT=$YS_HOME/msu YS_ONLY=$n python3 $D/tools/build_stream.py $O/m $O/s 2>/dev/null | head -1 > $O/s/out.txt; cut -c1-230 $O/s/out.txt; cp $O/s/stream.bin $O/s/stream.txt $O/; tail -1 $O/s/timing.txt > $O/timing.txt; awk 'END {print $5}' $O/stream.txt > $O/div.txt
python3 - $O <<'P'
import re, sys
O = sys.argv[1]; k, g = open(O + '/mg.txt').read().split(); loud = float(re.search(r'waves alike [\d.]+, ([+-][\d.]+) dB', open(O + '/s/out.txt').read())[1]); L = .70 * 93 / (float(g) * 10 ** (loud / 20) * .9 / 1.5 * 93 / 128 * .969); L = min(L, 124); open(O + '/meta.txt', 'w').write(f'0 {k} {round(L)}\n'); print(f'   loudness {loud:+.1f} dB, stream at level {L:.0f}')
P
done
