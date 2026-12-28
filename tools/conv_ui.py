"""Border, letters, bars and icons of the status area, from the disc (used by conv_ys1.py).
Sources: file 9 at $103E = 256 tiles (video memory tiles 256-511 of the original); its colours in file 8 at $5CBB;
file 15 at $DE89 = 80 tiles, 20 icons of 16x16 (5 swords, shields, armours, rings); their colours in file 14 at $4524.
The 30 items: the fourth set of the menus' pictures (file 14); table of picture and colour set for all 50 things in the code bank $82 at $6E7E."""
import struct
from ysmap import *
GLYPHS = " 0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ:/+-."
# colour sets: name -> (palette, colour number)
SETS = {'white': (6, 15), 'yellow': (6, 4), 'orange': (6, 12), 'magenta': (6, 9), 'cyan': (7, 10), 'green': (7, 13)}
PLACES = {0: 'MINEA', 1: 'PLAINS', 2: 'ZEPIK VILLAGE', 3: 'SHRINE', 4: 'SHRINE B1', 5: 'SHRINE B2', 6: 'MINE 1F', 7: 'MINE B1', 8: 'MINE B2',
          9: 'MINE DEPTHS', 42: 'SKY BRIDGE', 54: 'MOUNTAIN PATH', 56: 'BARBADO'}
from ysscenes import BOOK, REF, PLAY
if BOOK == 2:                                    # the names are those of the game's own list of places (a text of its last area)
    PLACES = {0: 'RANCE VILLAGE', 13: 'RANCE VILLAGE', **{i: 'RANCE VILLAGE' for i in range(36, 42)}, 1: 'ABANDONED MINE', 2: 'RUINS', 3: 'SMALL SHRINE', **{i: 'DIVINE AREA' for i in range(4, 9)}, 9: 'MINE', 10: 'MINE', 42: 'MINE',
              11: 'ICE PARK', 12: 'ICE PARK', 43: 'ICE PARK', **{i: 'BURNLAND' for i in (14, 15, 16, 44, 45)}, 17: 'BURNLAND VILLAGE', 18: 'RAMIA VILLAGE', **{i: 'WATER CANAL' for i in (27, 28, 29)}, 30: 'BELFRY', 46: 'DALLES ROOM',
              **{i: 'YS CORE' for i in (31, 32, 33, 34)}}
KIND, FIRST, THINGS = {1: (5, 20, 50), 2: (6, 24, 64)}[BOOK]          # pieces of each kind of gear, the first of the other things, all things
ELSE = {1: 'DARM TOWER', 2: 'SOLOMON SHRINE'}[BOOK]
def unpack(f, off):
    n = f[off] | f[off + 1] << 8; z = Lz(f, off + 2); return bytes(z.next() for _ in range(n))
def pack4(rows):
    """8x8 colour numbers -> 32 bytes"""
    o = bytearray(32)
    for y, r in enumerate(rows):
        for x, v in enumerate(r):
            for p, q in ((0, 0), (1, 1), (2, 16), (3, 17)): o[y * 2 + q] |= (v >> p & 1) << (7 - x)
    return bytes(o)
def dots(b): return [[sum((b[y * 2 + q] >> (7 - x) & 1) << p for p, q in ((0, 0), (1, 1), (2, 16), (3, 17))) for x in range(8)] for y in range(8)]
def build(disc, col):
    f8, f9, f14, f15 = (area_file(disc, n) for n in (8, 9, 14, 15)); P = unpack(f9, 0x103E); T = lambda n: P[(n - 256) * 32:(n - 255) * 32]
    w = lambda f, a: [f[a + i * 2] | f[a + 1 + i * 2] << 8 for i in range(16)]
    from ysarea import Area
    AR = Area(disc, REF); MENU = [AR.u(AR.u(6) + 2 * j) for j in range(4)]; wa = lambda s: [AR.u(MENU[1] + 1 + s * 32 + i * 2) for i in range(16)]          # the menus' colours and pictures: gear, other things
    p6, p7 = w(f8, 0x5CBB), wa(0); old7 = w(f14, 0x4524); near7 = lambda c: min(range(1, 15), key=lambda i: sum((x - y) ** 2 for x, y in zip((c >> 3 & 7, c >> 6, c & 7), (p7[i] >> 3 & 7, p7[i] >> 6, p7[i] & 7))))
    SETS.update({k: (7, near7(old7[v[1]])) for k, v in SETS.items() if v[0] == 7} if BOOK == 2 else {}); p6[15] = 0x1FF; p7[15] = 0x0C7          # (the menus' blue: neither the icons nor the letters use this colour of set 7)
    tiles = [bytes(32)]; idx = {tiles[0]: 0}
    def add(b):
        if b not in idx: idx[b] = len(tiles); tiles.append(b)
        return idx[b]
    m = [0] * 1024
    # the border as on the original's screen, columns 4-35 of its 40 (the part above and below our 256 dots)
    top = [[0x121 + i for i in range(15)] + [0x140 + i for i in range(16)] + [0x160 + i for i in range(9)], [0x131 + i for i in range(15)] + [0x150 + i for i in range(16)] + [0x170 + i for i in range(9)]]
    low = [[0x169 + i for i in range(7)] + [0x180 + i for i in range(16)] + [0x1A0 + i for i in range(16)] + [0x1C0], [0x179 + i for i in range(7)] + [0x190 + i for i in range(16)] + [0x1B0 + i for i in range(16)] + [0x1D0]]
    for r, cells in ((0, top[0]), (1, top[1]), (18, low[0]), (19, low[1])):
        for x in range(32): m[r * 32 + x] = 6 << 10 | add(T(cells[x + 4]))
    # letters in each colour
    def num(c): return 449 + int(c) if c.isdigit() else {':': 459, '/': 460}.get(c) or (461 + ord(c) - 65 if c < 'D' else 465 + ord(c) - 68)
    txt = []
    for pal, k in SETS.values():
        line = [0] * 96
        for g in GLYPHS:
            if g == ' ': rows = [[0] * 8] * 8
            elif g in '+-.':
                rows = [[0] * 8 for _ in range(8)]
                for y, x in {'+': [(3, i) for i in range(1, 6)] + [(i, 3) for i in range(1, 6)], '-': [(3, i) for i in range(1, 6)], '.': [(5, 2), (5, 3), (6, 2), (6, 3)]}[g]: rows[y][x] = 1
            else: rows = dots(T(num(g)))
            line[ord(g) - 32] = pal << 10 | add(pack4([[k if v else 0 for v in r] for r in rows]))
        txt += line
    # bars: a frame of one dot, filled 0-8 dots; two colour pairs; then the two ends
    bars = []
    for a, b in ((12, 10), (9, 8)):
        for n in range(9): bars.append(6 << 10 | add(pack4([[15] * 8] + [[a if x < n else 0 for x in range(8)]] * 3 + [[b if x < n else 0 for x in range(8)]] * 2 + [[15] * 8, [0] * 8])))
    bars.append(6 << 10 | add(pack4([[0] * 7 + [15]] * 7 + [[0] * 8]))); bars.append(6 << 10 | add(pack4([[15] + [0] * 7] * 7 + [[0] * 8])))
    k = disc.index(bytes(range(20)) + bytes(range(24, 30)) if BOOK == 1 else bytes([*range(6), *range(12, 18), *range(6, 12), *range(18, 24), 0x40, 0x41])); T = disc[k:k + THINGS]
    ic = bytes(AR.unpack(MENU[2])); icons = len(tiles); tiles.extend(ic[((T[i >> 2] & 63) * 4 + (i & 3)) * 32:][:32] for i in range(KIND * 16))
    # the items: 28 of 30 have the colours of set 7; the tiles of the other two take the closest colours of set 6 or 7
    g = bytes(AR.unpack(MENU[3])); items = []; pics = b''
    rgb = lambda c: (c >> 3 & 7, c >> 6, c & 7); far = lambda c, d: sum((x - y) ** 2 for x, y in zip(rgb(c), rgb(d)))
    for n in range(FIRST, THINGS):
        for q in range(4):
            k = ((T[n] & 63) * 4 + q) * 32; t = g[k:k + 32]; s = 7
            if T[n] >> 6:
                pB = wa(T[n] >> 6 if BOOK == 2 else 1)
                rows = dots(t); near = {}
                for S, P in ((6, p6), (7, p7)): m2 = {v: min(range(1, 16), key=lambda i: far(P[i], pB[v])) for v in range(1, 16)}; near[S] = (sum(far(P[m2[v]], pB[v]) for r in rows for v in r if v), [[m2[v] if v else 0 for v in r] for r in rows])
                s = min(near, key=lambda S: near[S][0]); t = pack4(near[s][1])
            items.append(s << 10 | 508 + q); pics += t          # four tiles for all of them: loaded when he takes something else in his hand
    assert len(tiles) <= 508, len(tiles)
    names = b''.join((PLACES.get(i, ELSE) if i < PLAY else '').ljust(16).encode() for i in range(57))
    pal = struct.pack('<32H', *(col(c) if i % 16 else 0 for i, c in enumerate(p6 + p7)))
    return dict(tiles=b''.join(tiles).ljust(0x4000, b'\0'), map=struct.pack('<1024H', *m), txt=struct.pack(f'<{len(txt)}H', *txt), names=names, bars=struct.pack('<20H', *bars), icon=struct.pack('<H', 7 << 10 | icons), items=struct.pack(f'<{len(items)}H', *items), pics=pics, pal=pal, count=len(tiles))
