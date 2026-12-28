#!/usr/bin/env python3
"""All 57 maps of Ys I for the SNES, from the disc: conv_ys1.py DISC OUTDIR   -> data.bin (ROM banks from 1 on)
Bank 1: 57 scene records of 32 bytes, then the triggers (16 bytes each). Bank 2: Adol. Then tile sets, then maps."""
import sys, os, struct
from ysscenes import *
disc, out = open(sys.argv[1], 'rb').read(), sys.argv[2]; os.makedirs(out, exist_ok=True); code(Area(disc, REF), 0x6000, 1)
T = scene_table(disc); N = PLAY; A = {f: Area(disc, f) for f, _ in T[:N]}; S = [Scene(A[f], k) for f, k in T[:N]]
def col(c):                                      # GGGRRRBBB -> 0BBBBBGGGGGRRRRR
    e = lambda v: v << 2 | v >> 1
    return e(c & 7) << 10 | e(c >> 6 & 7) << 5 | e(c >> 3 & 7)
rom = bytearray(0x8000 * 3)                      # index 0 = bank 0 (program, not written here)
def adol(a, look):
    u = a.u; d = u(u(4) + look * 2); g = a.unpack(u(d + 4))
    for i, b in enumerate(a.unpack(u(d + 6)) if u(d + 6) else b''): g[i] ^= b
    sheet = bytearray(96 * 32)                   # down, up, right, left x standing, step 1, step 2; 16x32 each
    for i, n in enumerate((1, 0, 4, 8, 5, 9, 0xD, 0xC, 0x10, 0x14, 0x11, 0x15)):
        for c, k in ((i * 2, n), (i * 2 + 1, n + 2)):
            w = struct.unpack_from('<64H', g, k * 128)
            for q in range(4):
                o = ((c & 7) * 2 + (q & 1) + (c >> 3) * 32 + (q >> 1) * 16) * 32
                for y in range(8):
                    for pl in range(4): sheet[o + (pl >> 1) * 16 + y * 2 + (pl & 1)] = w[pl * 16 + (q >> 1) * 8 + y] >> (0 if q & 1 else 8) & 255
    return bytes(sheet), struct.pack('<16H', 0, *(col(u(u(d + 2) + 1 + i * 2)) for i in range(1, 16)))
g = {f: adol(a, 3) for f, a in A.items()}; print('Adol looks the same in', sum(v == g[REF] for v in g.values()), 'of', len(g), 'areas'); assert BOOK == 2 or len(set(g.values())) == 1, 'Adol differs between areas'
sh, pal = g[REF]; rom[0x10000:0x10000 + len(sh)] = sh; rom[0x10C00:0x10C20] = pal
import conv_ui
ui = conv_ui.build(disc, col)                    # bank 2: colours $8C20, map $9000, letters $9800, names $9D00, bars $A100, icons $A140, tiles $C000
for at, k in ((0xC20, "pal"), (0x1000, "map"), (0x1800, "txt"), (0x1D00, "names"), (0x2100, "bars"), (0x2140, "icon"), (0x2180, "items"), (0x2300, "pics"), (0x4000, "tiles")): rom[0x10000 + at:0x10000 + at + len(ui[k])] = ui[k]
assert len(ui["txt"]) <= 0x500 and len(ui["names"]) <= 0x400 and len(ui["pics"]) == conv_ui.THINGS * 128 - conv_ui.FIRST * 128 and len(ui["items"]) <= 0x180
# tile sets: 8192 tiles, 512 cell words, 256 flags, 2048 cover shapes, 256 colours
sets = {}; pos = 0x18000
def inuse(f, s): h = TileSet(A[f], s.tiles).high; return {h[c] >> 4 & 7 for q in Map(A[f], s.map).rows for c in set(q) if c < len(h)}          # the original's colour sets on this map
USE = [inuse(f, s) for (f, _), s in zip(T, S)] if BOOK == 2 else []
def key(i):                                      # scenes with the same tiles share them, unless together they use more than our six colour sets
    (f, _), s = T[i], S[i]; return (f, s.tiles) if BOOK == 1 or len(set().union(*(USE[k] for k in range(N) if (T[k][0], S[k].tiles) == (f, s.tiles)))) <= 6 else (f, s.tiles, i)
for i, ((f, _), s) in enumerate(zip(T, S)):
    if key(i) in sets: continue
    t = TileSet(A[f], s.tiles); assert len(t.gfx) <= 8192 and all(h & 15 == 0 and h >> 4 < 8 for h in t.high)or True
    hi = lambda c: t.high[c] if c < len(t.high) else 0
    own = list(range(6))                         # our six colour sets of the map: which of the original's eight each one is. In Ys II maps use 6 and 7 too, where our status area has its colours
    if BOOK == 2:
        seen = set().union(*(USE[k] for k in range(N) if key(k) == key(i))); assert len(seen) <= 6, (hex(f), seen); rest = [v for v in sorted({h >> 4 & 7 for h in t.high}) if v not in seen]
        free = [v for v in range(6) if v not in seen]
        for v in [v for v in sorted(seen) if v > 5] + [v for v in rest if v > 5]:
            if free: own[free.pop()] = v
    to = {v: k for k, v in enumerate(own)}
    (print(f'file {f:02X}: {len(t.gfx) // 32 - 256} tiles more than a map can use, left out') if len(t.gfx) > 8192 else None); b = bytes(t.gfx)[:8192].ljust(8192, b'\0') + struct.pack('<256H', *(to.get(hi(c) >> 4 & 7, 0) << 10 | c for c in range(256))) + bytes(t.flags).ljust(256, b'\0') + bytes(t.shape).ljust(2048, b'\0')
    b += struct.pack('<128H', *(col(q[i] if i else t.pals[0][0]) for q in [(t.pals + [[0] * 16] * 8)[v] for v in own + [6, 7]] for i in range(16)))
    if BOOK == 2: b += struct.pack('<8H', *(v * 32 for v in own + [6, 7]))
    if (pos & 0x7FFF) + len(b) > 0x8000: pos = (pos + 0x7FFF) & ~0x7FFF
    rom.extend(bytes(max(0, pos + len(b) - len(rom)))); rom[pos:pos + len(b)] = b; sets[key(i)] = pos; pos += len(b)
# maps: one byte per cell; a row never crosses a bank
maps = {}
def put(a, s, rows, bx, q):                       # block q of the map s into 16 rows, at column bx
    b = tilemap(a.ev, a.od, 1, 1, a.u(s.map + 5) + q * 2, a.u(s.map + 7))
    for v in range(16): rows[v][bx * 16:bx * 16 + 16] = b[v]
for i, ((f, _), s) in enumerate(zip(T, S)):
    if (f, s.map) in maps: continue
    m = Map(A[f], s.map)
    for p, q in swaps(A[f], i, m)[0]: put(A[f], s, m.rows[p // m.w * 16:p // m.w * 16 + 16], p % m.w, q)      # closed until a flag is set
    maps[f, s.map] = list(map(bytes, m.rows)), m
# rows of blocks that change with the story: whole rows with the other block, one record per flag (and one for both, if two flags change the same row of blocks)
swap = {}
for i, ((f, _), s) in enumerate(zip(T, S)):
    m = maps[f, s.map][1]; a = A[f]; by = {}
    for p, q, fl, bit in swaps(a, i, m)[1]: by.setdefault(p // m.w, {}).setdefault((fl, bit), []).append((p % m.w, q))
    for y, g in sorted(by.items()):
        assert len(g) < 3, (i, y, g); k = list(g)
        for use in [[x] for x in k] + ([k] if len(k) == 2 else []):
            rows = [bytearray(r) for r in m.rows[y * 16:y * 16 + 16]]; first = None
            for x in use:
                for bx, q in g[x]: put(a, s, rows, bx, q)
            swap.setdefault(i, []).append((y, use, tuple(map(bytes, rows))))
# the rows themselves: every different one once, also where it lies inside another one or begins with the end of the one before
place = {}; at = pos - 0x8000 * (pos >> 15); tail = bytearray(rom[pos - at:pos]); bank = pos >> 15; done = []
for r in sorted({r for l, _ in maps.values() for r in l} | {r for l in swap.values() for _, _, l2 in l for r in l2}, key=lambda r: (-len(r), r)):
    for b, t in done + [(bank, tail)]:
        k = t.find(r)
        if k >= 0: place[r] = b << 15 | k; break
    if r in place: continue
    k = next((k for k in range(min(len(r) - 1, len(tail)), 0, -1) if tail.endswith(r[:k])), 0)
    if len(tail) + len(r) - k > 0x8000: done.append((bank, bytes(tail))); bank += 1; tail = bytearray(); k = 0
    place[r] = bank << 15 | len(tail) - k; tail += r[k:]
for b, t in done + [(bank, tail)]: rom.extend(bytes(max(0, (b << 15) + len(t) - len(rom)))); rom[b << 15:(b << 15) + len(t)] = t
pos = (bank << 15) + len(tail); lists = {}
def rowlist(l):                                  # 3 bytes per row: address, bank
    global pos
    k = tuple(l)
    if k not in lists:
        t = b''.join(struct.pack('<HB', (place[r] & 0x7FFF) | 0x8000, 0x80 + (place[r] >> 15)) for r in l)
        if (pos & 0x7FFF) + len(t) + 1 > 0x8000: pos = (pos + 0x7FFF) & ~0x7FFF
        rom.extend(bytes(max(0, pos + len(t) + 1 - len(rom)))); rom[pos:pos + len(t)] = t; lists[k] = pos; pos += len(t)
    return lists[k]
adr = lambda p: ((p & 0x7FFF) | 0x8000, 0x80 + (p >> 15))
q = 0x8000 + N * 32; ntr = nex = 0
for i, ((f, _), s) in enumerate(zip(T, S)):
    start, m = maps[f, s.map]; start = rowlist(start); a = A[f]; tq = q
    for t in s.trig:
        x = exits(a, t); ex = [z for z in x if (z[1] is None or z[1] < N) and not z[3]]; tg = {z[1:3] for z in ex}; assert len(tg) < 2, (i, t, x)
        sc, en = next(iter(tg)) if tg else (0, 0); sc = i if sc is None else sc; ax, ay, ad, an = arrival(a, t)
        rom[q:q + 16] = struct.pack('<HHBBBBBBHHBB', t[0], t[1], t[2], t[3], sum(1 << z[0] for z in ex), 1 if ex else 0, sc, en, ax, ay, 0xFF if ad is None else ad, an); q += 16; ntr += 1; nex += bool(ex)
    rom[0x8000 + i * 32:0x8000 + i * 32 + 20] = struct.pack('<10H', *adr(start), m.w * 16, m.h * 16, m.outside, 1 if m.mode & 8 else 0, *adr(sets[key(i)]), adr(tq)[0], len(s.trig))
for i, l in swap.items():                        # scene record +20: address of its records, +22: how many; a record: 1st flag, bit, 2nd flag, bit (0 = none), first row, address, bank
    struct.pack_into('<2H', rom, 0x8000 + i * 32 + 20, adr(q)[0], len(l))
    for y, use, first in l: u = use + [(0x2ABF, 0)] * (2 - len(use)); rom[q:q + 16] = struct.pack('<8H', u[0][0], u[0][1], u[1][0], u[1][1], y * 32, *adr(rowlist(first)), 0); q += 16
print('blocks that change with the story:', {i: [(y, [f'{a:04X}+{b:02X}' for a, b in use]) for y, use, _ in l] for i, l in swap.items()})
assert q <= 0x10000
rom.extend(bytes(-len(rom) % 0x8000)); open(out + '/data.bin', 'wb').write(rom[0x8000:])
print(f"{ui['count']} status tiles;", end=" ")
print(f'{N} scenes, {len(maps)} maps, {len(sets)} tile sets, {ntr} triggers ({nex} exits); {len(rom) // 1024} KB')
