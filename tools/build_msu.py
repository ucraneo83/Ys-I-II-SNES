#!/usr/bin/env python3
"""build_msu.py IMAGE.chd DATA.bin OUT_DIR [TRACK ...]   the disc's audio tracks and the streamed speech of Ys I as files for MSU-1, from the user's own disc:
OUT_DIR/ys-snes.msu (empty), ys-snes-N.pcm (N = track of the disc; 96, 100, 104 = speech). Every block is checked against the image's own CRC-16. Existing files stay."""
import ctypes, os, struct, subprocess, sys, zlib
import numpy as np
T = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, T)
from chd_cd import Chd, FRAME
VOICE = (0x60, 0x64, 0x68); chd, data, out = sys.argv[1:4]; want = [int(x) for x in sys.argv[4:]]
os.makedirs(out, exist_ok=True); so = os.path.join(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/build'), f'cdfl{os.getpid()}.so')
subprocess.run(['gcc', '-O2', '-shared', '-fPIC', '-o', so, T + '/cdfl.c'], check=True); lib = ctypes.CDLL(so); os.remove(so); lib.crc16.restype = ctypes.c_uint16
def save(n, pcm, loop=0):
    p = f'{out}/ys-snes-{n}.pcm'
    with open(p + '.tmp', 'wb') as g: g.write(b'MSU1' + struct.pack('<I', loop) + pcm)
    os.replace(p + '.tmp', p)
c = Chd(chd); F = c.frames; S = F * 588; bad = blocks = 0
def hunk(n):
    """-> samples (S, 2) of one block"""
    global bad, blocks
    t, off, ln, crc = c.map[n]
    if t == 5: return hunk(off)
    if t == 4 or c.codecs[t] != 'cdfl':
        r = c.read_hunk(n); fr = r if isinstance(r, list) else [r[i * FRAME:i * FRAME + 2352] for i in range(F)]; return np.frombuffer(b''.join(fr), '>i2').reshape(-1, 2).astype('<i2')
    c.f.seek(off); raw = c.f.read(ln); buf = (ctypes.c_int16 * (2 * S))(); used = lib.cdfl(raw, ln, buf, S); blocks += 1
    a = np.frombuffer(buf, '<i2').reshape(-1, 2)
    if used < 0: bad += 1; return a
    be = a.astype('>i2').tobytes(); subc = zlib.decompressobj(-15).decompress(raw[used:], F * 96); whole = b''.join(be[i * 2352:(i + 1) * 2352] + subc[i * 96:(i + 1) * 96] for i in range(F))
    bad += lib.crc16(whole, len(whole), 0xFFFF) != crc
    return a
open(f'{out}/ys-snes.msu', 'wb').close(); done = []
for t in c.tracks:
    n = int(t['TRACK'])
    if t['TYPE'] != 'AUDIO' or want and n not in want or os.path.exists(f'{out}/ys-snes-{n}.pcm'): continue
    pre = int(t['PREGAP']) if t.get('PGTYPE', '').startswith('V') else 0; a, b = t['start'] + pre, t['start'] + int(t['FRAMES'])
    x = np.concatenate([hunk(h) for h in range(a // F, (b + F - 1) // F)]); x = x[(a % F) * 588:][:(b - a) * 588]; save(n, x.tobytes()); done.append(f'{n}: {len(x) / 44100:.0f} s, peak {np.abs(x.astype(int)).max()}, rms {20 * np.log10(np.sqrt(np.mean(x[::7].astype(float) ** 2)) / 32768 + 1e-9):.1f} dB')
data_ = open(data, 'rb').read()
def speech(n):
    """a file of the original's streamed ADPCM (OKI MSM5205, 32100 / 2 values a second), level as on the console beside the disc"""
    size = data_[64 * 2048 + 0x181 + n]; d = data_[(n + 2) * 32 * 2048:][:size * 2048]; step = [int(16 * 1.1 ** k) for k in range(49)]; shift = (-1, -1, -1, -1, 2, 4, 6, 8)
    s, i, o = 2048, 0, []
    for b in d:
        for q in (b >> 4, b & 15):
            v = step[i]; e = v // 8 + (v // 4 if q & 1 else 0) + (v // 2 if q & 2 else 0) + (v if q & 4 else 0); s = max(0, min(4095, s - e if q & 8 else s + e)); i = max(0, min(48, i + shift[q & 7])); o.append(s - 2048)
    raw = np.clip(np.array(o, float) * 0.42735 * 16 / 0.5, -32768, 32767).astype('<i2').tobytes()
    r = subprocess.run(['ffmpeg', '-loglevel', 'error', '-f', 's16le', '-ar', '16050', '-ac', '1', '-i', '-', '-af', 'highpass=f=20', '-ar', '44100', '-ac', '2', '-f', 's16le', '-'], input=raw, capture_output=True, check=True).stdout
    save(n, r); y = np.frombuffer(r, '<i2').astype(float); done.append(f'{n}: speech, {len(y) / 88200:.1f} s, peak {np.abs(y).max():.0f}, rms {20 * np.log10(np.sqrt(np.mean(y ** 2)) / 32768 + 1e-9):.1f} dB, average {y.mean():.0f}')
for n in VOICE:
    if (not want or n in want) and not os.path.exists(f'{out}/ys-snes-{n}.pcm'): speech(n)
print('\n'.join(done)); print(f'{len(done)} tracks written, {blocks} blocks, {bad} with a wrong checksum'); sys.exit(bad > 0)
