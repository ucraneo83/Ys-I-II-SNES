#!/usr/bin/env python3
"""Data the translated logic needs, from the disc: conv_logic.py DISC OUT.bin     (goes to ROM bank $C0 on)
OUT.bin.areas: the 32 KB images of the areas one after the other, for film_pack.py (they lie packed on the cartridge).
Bank $C0: $8000 4 bytes per disc file: number of its image (1 on, 0 = none), 0, address of its list of packed blocks (0 = none);
then the lists, 10 bytes per block: packed address, sprite set (0 = none: tiles), size in words, address and bank of the
converted pictures (bank 0 = nothing to draw), 0; end: packed address $FFFF.
Pictures: 128 bytes per 16x16 cell = 4 SNES tiles (top left, top right, bottom left, bottom right)."""
import os, struct, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../tools')
from ysscenes import *
disc = open(sys.argv[1], 'rb').read(); T = scene_table(disc); HOUSES = {1: (64, 73), 2: (48, 56)}[BOOK]; FILES = sorted({f for i, (f, _) in enumerate(T) if playable(T, i)}); BANK = 0xC0
out = bytearray(0x8000); LET, LETAT = {1: (9, 0x103E), 2: (0x31, 0x103F)}[BOOK]; lists = {f: [] for f in FILES + [LET]}; blob, where = bytearray(), {}
A = {f: Area(disc, f) for f in FILES}
water = bytearray()      # tiles of the map of the water canal: the last block of the ROM (mkrom.py)
images = b''.join(bytes(A[f].ev[:0x8000]).ljust(0x8000, b'\0') for f in FILES); PICS = 0x8000
def cells(g):
    r = bytearray()
    for k in range(0, len(g) & ~127, 128):
        w = struct.unpack_from('<64H', g, k)
        for q in range(4):
            t = bytearray(32); sh = 0 if q & 1 else 8
            for y in range(8):
                for p in range(4): t[(p >> 1) * 16 + y * 2 + (p & 1)] = w[p * 16 + (q >> 1) * 8 + y] >> sh & 255
            r += t
    return bytes(r)
def put(g):
    c = cells(g)
    if c not in where: where[c] = len(blob); blob.extend(c); blob.extend(bytes(-len(blob) % 512))      # 256 words of the original's video memory = 512 bytes: never across a bank
    p = PICS + where[c]; return p & 0x7FFF | 0x8000, BANK + (p >> 15)
def raw(b):
    if b not in where:
        if (PICS + len(blob) & 0x7FFF) + len(b) > 0x8000: blob.extend(bytes(0x8000 - (PICS + len(blob) & 0x7FFF)))      # never across a bank
        where[b] = len(blob); blob.extend(b); blob.extend(bytes(-len(blob) % 512))
    p = PICS + where[b]; return p & 0x7FFF | 0x8000, BANK + (p >> 15)
def size(a, off): return (a.od[off] | a.od[off + 1] << 8) >> 1
def add(f, packed, d, n, at, kind=0):           # kind: 0 sprites, 1 tiles of a portrait, 2 its map, 3 icons
    e = (packed, d, n, at[0], at[1] | kind << 8)
    if e not in lists[f]: lists[f].append(e)
for f in FILES:
    a = A[f]; u = a.u
    for look in range({1: 4, 2: 7}[BOOK]):       # Adol: without and with sword and shield; in Ys II three more looks
        d = u(u(4) + look * 2); g = a.unpack(u(d + 4)); x = a.unpack(u(d + 6)) if u(d + 6) > 1 else b''
        for i, b in enumerate(x): g[i] ^= b
        add(f, u(d + 4), d, len(g) >> 1, put(g))
    for i, (ff, k) in enumerate(T):
        if ff != f or not playable(T, i): continue
        s = Scene(a, k); add(f, u(s.tiles + 8), 0, size(a, u(s.tiles + 8)), (0, 0))
        if s.sprites < 0x8000: g = a.unpack(u(s.sprites + 4)); add(f, u(s.sprites + 4), s.sprites, len(g) >> 1, put(g))
    m = u(6); w = [u(m + 2 * k) for k in range(4)]; g = a.unpack(u(w[0] + 4)); add(f, u(w[0] + 4), w[0], len(g) >> 1, put(g))      # menus: cursor, icons of the gear, icons of the inventory
    for p in w[2:]: g = bytes(a.unpack(p)); add(f, p, 0, size(a, p), raw(g.ljust(-(-len(g) // 512) * 512, b'\0')), 3)
    for i, (ff, k) in enumerate(T):             # houses: portrait (map, tiles) and people
        if ff != f or not HOUSES[0] <= i < HOUSES[1]: continue
        q = u((8 + k) * 2); pic, ts, spr = (u(q + 1 + j * 2) for j in range(3)); g = a.unpack(u(ts + 8)); z = Lz(a.od, pic); g = bytes(g[:4096]); assert len(g) <= 4096
        add(f, u(ts + 8), 0, size(a, u(ts + 8)), raw(g.ljust(-(-len(g) // 512) * 512, b'\0')), 1); add(f, pic, 0, 256, raw(bytes(z.next() for _ in range(512))), 2)
        if spr < 0x8000: g = a.unpack(u(spr + 4)); add(f, u(spr + 4), spr, len(g) >> 1, put(g))
    for q in range(0x6000, 0x7FF0):              # sets an area loads by itself: LDA #lo / STA $10 / LDA #hi / STA $11 / JSR $4893
        b = a.ev[q:q + 11]
        if b[0] == 0xA9 and b[2:5] == b'\x85\x10\xa9' and b[6:11] == b'\x85\x11\x20\x93\x48': p = b[1] | b[5] << 8; g = a.unpack(p); add(f, p, 0, len(g) >> 1, put(g)); print(f'file {f:02X} {q:04X} loads {p:04X}: {len(g) // 128} cells')
    if (BOOK, f) == (2, 0x48):                    # the water canal: tiles of the map that the area changes while it runs (waterfall, the water let in), table at $670A: block, place in the video memory
        for k in range(11): p = u(0x670A + k * 4); g = bytes(a.unpack(p)); add(f, p, 0, len(g) >> 1, (0x8000 + len(water), 0x7D), 4); water += g; print(f"file {f:02X} tiles {k}: {len(g) // 32} from {(u(0x670A + k * 4 + 2) >> 4):02X} on")
    for p in {(2, 0x46): (0x519D, 0x5D14)}.get((BOOK, f), ()): g = a.unpack(p); add(f, p, 0, len(g) >> 1, put(g))          # the figure of the belfry: its two forms, table at $68F0
    for q in range(0x6000, 0x7FF8):              # and sets by their description (bosses): LDA #lo / STA $1E / LDA #hi / STA $1F
        b = a.ev[q:q + 8]
        if b[0] == 0xA9 and b[2:5] == b'\x85\x1e\xa9' and b[6:8] == b'\x85\x1f':
            d = b[1] | b[5] << 8
            if d >= 0x6000 and BOOK == 1: continue             # (a table in the program, for something else; in Ys II some descriptions lie there)
            if d >= 0x7FF0: continue
            p = u(d + 4); fits = p < 0xFFFE and 0 < size(a, p) <= (0x2000 if BOOK == 1 else 0x3000) and size(a, p) % (64 if BOOK == 1 else 16) == 0; assert fits or BOOK == 2, (hex(f), hex(q), hex(d), hex(p))
            if not fits: print(f'file {f:02X} {q:04X}: {d:04X} is not a set of pictures'); continue
            g = a.unpack(p); add(f, p, d, len(g) >> 1, put(g)); print(f'file {f:02X} {q:04X} loads set {d:04X}: {len(g) // 128} cells')
c = area_file(disc, LET); z = Lz(c, LETAT + 2); [z.next() for _ in range(c[LETAT] | c[LETAT + 1] << 8)]          # the second block follows the first
#                         # one file, all packed: letters and frames, read at the start
for p in (LETAT, z.p): add(LET, p, 0, (c[p] | c[p + 1] << 8) >> 1, (0, 0)); print(f'file {LET} block {p:04X}: {(c[p] | c[p + 1] << 8)} bytes')
q = 0x200
for f, l in lists.items():
    out[f * 4] = 1 + FILES.index(f) if f in FILES else 0; struct.pack_into('<H', out, f * 4 + 2, 0x8000 + q)
    for e in l: struct.pack_into('<5H', out, q, *e); q += 10
    struct.pack_into('<H', out, q, 0xFFFF); q += 2
assert q <= 0x1000                              # $9000: all colours at 8 levels of brightness, as the original's table at $82:78E9
V = [int(x) for x in '0000000000000001000011120001122300112234001223450012345601234567']
struct.pack_into('<4096H', out, 0x1000, *(V[(c & 7) << 3 | l] | V[(c >> 3 & 7) << 3 | l] << 3 | V[c >> 6 << 3 | l] << 6 for l in range(8) for c in range(512)))
# $E000: the 512 colours, GGGRRRBBB to SNES
e = lambda v: v << 2 | v >> 1
struct.pack_into('<512H', out, 0x6000, *(e(c & 7) << 10 | e(c >> 6 & 7) << 5 | e(c >> 3 & 7) for c in range(512)))
# window tiles: $B000 256 tiles of 32 bytes, $D000 the number for each of the original's 256 letter tiles
z = Lz(c, LETAT + 2); let = bytes(z.next() for _ in range(8192)); z = Lz(c, 0); font = bytes(z.next() for _ in range(1536)); codes = [*range(0xF0, 0xF9), *range(0xC1, 0xE9)]; assert len(codes) < 64
for i, k in enumerate(codes, 1): out[0x3000 + i * 32:0x3020 + i * 32] = let[k * 32:k * 32 + 32]; out[0x5000 + k] = i
for g in range(96):                             # letters: colour 15
    for h in range(2):
        b = font[g * 16 + h * 8:][:8]; q_ = 0x3000 + (64 + g * 2 + h) * 32; out[q_:q_ + 32] = bytes(v for x in b for v in (x, x)) * 2
for g in range(96):                             # for proportional text: 16 lines per letter; first dot and width
    out[0x5100 + g * 16:0x5110 + g * 16] = font[g * 16:g * 16 + 16]; m = 0
    for b in font[g * 16:g * 16 + 16]: m |= b
    out[0x5700 + g * 2:0x5702 + g * 2] = bytes([next(k for k in range(8) if m >> 7 - k & 1), 0]) if m else bytes(2)
    if m: out[0x5701 + g * 2] = 8 - next(k for k in range(8) if m >> k & 1) - out[0x5700 + g * 2]
arrow = [let[o_] | let[o_ + 1] | let[o_ + 16] | let[o_ + 17] for o_ in range(0xF8 * 32, 0xF8 * 32 + 16, 2)]; lead = next(k for k in range(8) if any(x >> 7 - k & 1 for x in arrow))
out[0x57C0:0x57C8] = bytes(x << lead & 255 for x in arrow); print('arrow', lead, [f'{x << lead & 255:08b}' for x in arrow])
open(sys.argv[2], 'wb').write(out + blob); open(sys.argv[2] + '.areas', 'wb').write(images); open(sys.argv[2] + '.water', 'wb').write(water)
print(len(FILES), 'areas,', sum(map(len, lists.values())), 'packed blocks, pictures', len(blob) // 1024, 'KB, all', (len(out) + len(blob)) // 1024, 'KB, areas', len(images) // 1024, 'KB (to be packed)')
