#!/usr/bin/env python3
"""Everything of an area straight from the disc (formats: docs/FORMATS.md)."""
from ysmap import *
class Area:
    def __init__(self, disc, n):
        self.ev, self.od = area_file(disc, n), area_file(disc, n + 1); self.u = lambda a: self.ev[a] | self.ev[a + 1] << 8
    def unpack(self, off):
        n = self.od[off] | self.od[off + 1] << 8; z = Lz(self.od, off + 2); return bytearray(z.next() for _ in range(n))
class TileSet:
    def __init__(self, a, p):
        u = a.u; self.high = a.ev[u(p):][:256]; self.flags = a.ev[u(p + 2):][:256]; self.shape = a.ev[u(p + 4):][:2048]
        q = u(p + 6); self.pals = [[u(q + 1 + i * 32 + k * 2) for k in range(16)] for i in range(a.ev[q])]; self.gfx = a.unpack(u(p + 8))
class Map:
    def __init__(self, a, p):
        e = a.ev; self.w, self.h, self.mode, self.outside = e[p:p + 4]
        self.rows = tilemap(e, a.od, self.w, self.h, a.u(p + 5), a.u(p + 7))
    def at(self, x, y): return self.rows[y][x] if 0 <= x < self.w * 16 and 0 <= y < self.h * 16 else self.outside
# --- walking rule ($80:525B, $81:76F5): cells; layer = bits 6-7 kept by the walker
DX, DY = (0, 0, 1, -1), (1, -1, 0, 0)          # 0 down, 1 up, 2 right, 3 left
def enter(m, t, cx, cy, d, layer, need):
    a, b = t.flags[m.at(cx, cy)], t.flags[m.at(cx + 1, cy)]
    if a & need == need or b & need == need: return None
    c = (b if d == 2 else a) & 0xC0
    return c ^ 0xC0 if c else layer
def try_step(m, t, cx, cy, d, layer):
    f = t.flags[m.at(cx + (d == 2), cy)]; c = f & 0xC0
    need = 0xC0 if f & 0x20 or c == 0xC0 else c ^ 0xC0 if c else layer or 0xC0
    return enter(m, t, cx + DX[d], cy + DY[d], d, layer, need), need
def step(m, t, cx, cy, d, layer):
    """-> (direction walked or None, new layer)"""
    r, need = try_step(m, t, cx, cy, d, layer)
    if r is not None: return d, r
    x, y = cx + DX[d], cy + DY[d]                # blocked: look one cell to each side of the blocked place
    for s in ((0, 1) if d >= 2 else (2, 3)):
        l2 = enter(m, t, x + DX[s], y + DY[s], d, layer, need)
        if l2 is not None:
            r, _ = try_step(m, t, cx, cy, s, l2); return (s, r) if r is not None else (None, layer)
    return None, layer
