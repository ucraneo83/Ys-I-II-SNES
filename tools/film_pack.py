#!/usr/bin/env python3
"""film_pack.py OUT.bin OUT.inc FIRST_BANK_INDEX FILM.pickle[:PICTURE=TRACK,...] ...   the converted cutscenes (conv_film.py), packed, for the cartridge.
FIRST_BANK_INDEX: place in mkrom.STREAM_BANKS where the music ends. PICTURE=TRACK: a piece of the CD begins there (number of the recorded picture).
Unpacked, a film is a row of records: length in bytes (2), entries (1), pictures until the next record (2, 0 = the end), per entry kind, where to (2), size (2); then the entries' data in the same order.
Packed: tokens as in LZ4 (high nibble: bytes that follow as they are, low nibble: length of a copy - 4, 15 = one more byte (255: another one) to add; then the bytes, then how far back, 2 bytes, 0 = no copy).
A bank ends with $00 $00 $00 and the film goes on in the next one. Copies reach back at most 60000 bytes: film.asm unpacks into the 64 KB of bank $7F, round and round"""
import os, pickle, shutil, struct, subprocess, sys, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from mkrom import STREAM_BANKS
def tokens(d):
    """-> [(literals, length, distance)]: the shortest sequence there is (lz.c)"""
    t = tempfile.mkdtemp(); subprocess.run(['gcc', '-O2', '-w', '-o', t + '/lz', os.path.dirname(os.path.abspath(__file__)) + '/lz.c'], check=True); open(t + '/a', 'wb').write(d); subprocess.run([t + '/lz', t + '/a', t + '/b'], check=True)
    q = open(t + '/b', 'rb').read(); shutil.rmtree(t); r = []; i = 0
    for a, l, o in struct.iter_unpack('<3i', q): r.append((d[i:i + a], l, o)); i += a + l
    assert i == len(d); return r
def ext(v): return b'' if v < 15 else bytes([255] * ((v - 15) // 255) + [(v - 15) % 255])
def token(q, l, o):
    a = len(q); b = l - 4 if l else 0; return bytes([min(a, 15) << 4 | min(b, 15)]) + ext(a) + q + struct.pack('<H', o) + (ext(b) if l else b'')
def pack(d, used=0):
    """-> list of pieces, one per bank (at most 32768 bytes each); the first bank has 'used' bytes already"""
    out = [bytearray()]; cap = [32765 - used]; room = lambda: (cap[0] if len(out) == 1 else 32765) - len(out[-1])
    for q, l, o in tokens(d):
        while True:
            t = token(q, l, o)
            if len(t) <= room() and len(q) <= 2000: out[-1] += t; break
            n = min(len(q), 2000, room() - 3 - (max(0, room() - 18) // 255 + 1))          # what still fits of the bytes that follow as they are: up to the very end of the bank
            if n > 0 and (n < len(q) or l): out[-1] += token(q[:n], 0, 0); q = q[n:]
            if len(token(q[:2000], l if len(q) <= 2000 else 0, o)) > room() and (n <= 0 or len(q)): out.append(bytearray())
    return out
def unpack(banks):
    r = bytearray()
    for b in banks:
        i = 0
        while i < len(b):
            t = b[i]; i += 1; a = t >> 4
            if a == 15:
                while True:
                    v = b[i]; i += 1; a += v
                    if v < 255: break
            r += b[i:i + a]; i += a; o = b[i] | b[i + 1] << 8; i += 2
            if o:
                l = t & 15
                if l == 15:
                    while True:
                        v = b[i]; i += 1; l += v
                        if v < 255: break
                for _ in range(l + 4): r.append(r[-o])
    return bytes(r)
KIND = {'V': 0, 'C': 2, 'O': 4, 'L': 6, 'M': 8, 'S': 10}
def lines(b, win):                  # 7 bytes per part (lines, 0, layers, two scroll values), first and last dot that are shown -> length of the first table, three HDMA tables: layers, scrolling, window (black parts: none)
    t = bytearray(); s = bytearray(); w = bytearray(); assert len(b) // 7 <= 25, 'too many parts of a picture'
    for k in range(0, len(b), 7): c, _, tm, hx, vy = struct.unpack_from('<3BHH', b, k); t += bytes((c, tm & 0x7F)); w += bytes((c, 1, 0) if tm & 0x80 else (c, *win)); s += struct.pack('<BHH', c, hx, vy)
    return bytes([len(t) + 1]) + bytes(t) + b'\0' + bytes(s) + b'\0' + bytes(w) + b'\0'
def film(q, tracks, last=0):      # last: its last picture stays until this one
    recs = []; blob = q['blob']; win = (0, 255); part = None
    for f, ops in zip(q['frames'], q['ops']):
        e = bytearray(); d = bytearray(); c = 0; new = False
        for o in ops:
            b = blob[o[2]:o[2] + o[3]]
            if o[0] == 'W': win = (o[1] & 255, o[1] >> 8); new = True; continue          # first and last dot of the line that are shown
            if o[0] == 'L': part = b; new = True; continue
            e += struct.pack('<BHH', KIND[o[0]], o[1], len(b)); d += b; c += 1
        if new: b = lines(part, win); e += struct.pack('<BHH', 6, 0, len(b)); d += b; c += 1
        if q.get('title') and f == q['title']['pause']: e += struct.pack('<BHH', 14, 0, 0); c += 1          # here it waits for START
        if f in tracks: e += struct.pack('<BHH', 8, tracks[f], 0); c += 1
        if c: assert c < 255; recs.append((f, c, bytes(e), bytes(d)))
    end = max(q['frames'][-1], last); r = bytearray()
    for i, (f, c, e, d) in enumerate(recs): r += struct.pack('<HBH', 5 + len(e) + len(d), c, (recs[i + 1][0] if i + 1 < len(recs) else end + 1) - f) + e + d
    return bytes(r) + struct.pack('<HBH', 5, 0, 0), len(recs)
if __name__ == '__main__':
    menu = ''; out, inc, first = sys.argv[1], sys.argv[2], int(sys.argv[3]); banks = [bytearray()]; tab = {'FILMTAB': [], 'AREATAB': []}
    def place(which, d):         # behind what is there already: number of the bank, address in it
        p = pack(d, len(banks[-1])); assert unpack(p) == d, 'packed wrongly'
        if not p[0] and len(p) > 1: banks[-1] += b'\0\0\0'; banks.append(bytearray()); p = p[1:]
        tab[which].append((len(banks) - 1, 0x8000 + len(banks[-1]))); banks[-1] += p[0]
        for b in p[1:]: banks[-1] += b'\0\0\0'; banks.append(bytearray(b))
        if len(banks[-1]) > 32740: banks[-1] += b'\0\0\0'; banks.append(bytearray())
        return sum(map(len, p))
    for arg in sys.argv[4:]:
        name, _, tr = arg.partition(':')
        if name.endswith('.areas'): im = open(name, 'rb').read(); z = [place('AREATAB', im[k:k + 32768]) for k in range(0, len(im), 32768)]; print(f'{len(z)} areas, {len(im) // 1024} KB, packed {sum(z) // 1024} KB'); continue
        q = pickle.load(open(name, 'rb')); ti = q.get('title')
        if ti: menu = f'.DEFINE TITLEF {len(tab["FILMTAB"])}\n.DEFINE TITLEN {len(ti["index"])}\nTITLEIX:\n  .db ' + ', '.join(map(str, ti['index'])) + '\nTITLEST:\n  .dw ' + ', '.join(f'TITLES{k}' for k in range(18)) + '\n' + ''.join(f'TITLES{k}:\n  .dw ' + ', '.join(map(str, v)) + '\n' for k, v in enumerate(ti['states']))          # the title's menu (film.asm)
        tr = [x.split('=') for x in tr.split(',') if x]; d, n = film(q, {int(a): int(b) for a, b in tr if a != 'end'}, max([int(b) for a, b in tr if a == 'end'] + [0])); z = place('FILMTAB', d); print(f'{os.path.basename(name)}: {n} records, {len(d) // 1024} KB, packed {z // 1024} KB, {len(q["frames"]) / 60:.0f} s')
    if not banks[-1]: banks.pop()
    use = STREAM_BANKS[first:first + len(banks)]; assert len(use) == len(banks) and max(map(len, banks)) <= 32768, f'{len(banks)} banks of cutscenes and areas, {len(STREAM_BANKS) - first} are free'
    open(out, 'wb').write(b''.join(bytes(b).ljust(32768, b'\0') for b in banks)); open(inc, 'w').write(menu + ''.join(f'{k}:\n' + ''.join(f'  .dw {a}, ${b:04X}\n' for a, b in v) for k, v in tab.items()) + 'FILMBANK:\n' + '  .db ' + ', '.join(f'${(b + 0x80) & 0xFF:02X}' for b in use) + '\n'); print(len(banks), 'banks for', len(tab['FILMTAB']), 'cutscenes and', len(tab['AREATAB']), 'areas,', len(STREAM_BANKS) - first - len(banks), 'left')
