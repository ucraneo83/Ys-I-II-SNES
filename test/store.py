"""What the sound chip's store ($C000) holds when a chunk of a piece has arrived (Burst in src/sound.spc): used by stream_check.py and stream2_check.py"""
import os
S = os.environ.get('YS_STREAM', os.path.join(os.environ.get('YS_HOME', os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '')), 'stream')) + '/'; T = {int(l.split()[0]): list(map(int, l.split())) for l in open(S + 'stream.txt')}; g = open(S + 'stream.bin', 'rb')
def shape(n): return (104, 153) if T[n][4] & 128 else (59, 270)          # whole blocks: 104 chunks of 17, packed ones: 59 of 30
def slots(n):                   # {what lies in the store: [numbers of the chunk in the piece]}
    _, first, loop, total, div = T[n]; g.seek(first * 153); s = g.read(total * 153); R = {}; C = []
    for k in range(total): d = s[k * 153:][:153]; C.append(b''.join(d[2 * i:2 * i + 2] + d[102 + i:103 + i] for i in range(51)))
    if div & 128: [R.setdefault(c, []).append(k) for k, c in enumerate(C)]; return R
    book = b''.join(C[:14])
    for k, c in enumerate(C[14:], 14): R.setdefault(b''.join(bytes((c[b * 5] & 0xFC,)) + b''.join(bytes((book[z + q], book[z + 256 + q])) for z in ((c[b * 5] & 3) * 512,) for q in c[b * 5 + 1:b * 5 + 5]) for b in range(30)), []).append(k)
    return R
def read(m, w, n): W, Z = shape(n); x = bytearray(m[w % W * Z:][:Z]); x[Z - 9] &= 0xFC; return bytes(x)          # (without the mark of the end)
