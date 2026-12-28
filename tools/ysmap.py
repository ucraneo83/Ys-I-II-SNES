#!/usr/bin/env python3
"""Decode a map of Ys Book I & II from the disc data (format read from the game's code, bank $81:6A3A-6C2D).

An area is two files: code and tables (32 KB, CD RAM $6000) and packed data (64 KB, ADPCM RAM). A map: width x height blocks of 16x16 cells, one byte per cell.
  block table: 16-bit entries, row by row; $FFxx = a block filled with xx; bit 15 = stored by columns;
  otherwise the offset of the block in the packed file (LZSS: 256-byte window, write position starts at $EF).
  palette table: one byte per tile number = high byte of the map cell (before the base is added)."""
SEC = 2048
def area_file(disc, n):
    size = disc[64 * SEC + 0x181 + n]
    return disc[(n + 2) * 32 * SEC:][:size * SEC]
class Lz:
    """Stream unpacker, as $80:507B (start) and $80:508C (next byte)."""
    def __init__(self, d, pos):
        self.d, self.p, self.bits, self.n = d, pos, 0, 0
        self.win, self.w, self.left, self.r = bytearray(256), 0xEF, 0, 0
    def get(self, k):
        while self.n < k:
            self.bits = self.bits << 8 | self.d[self.p]; self.p += 1; self.n += 8
        self.n -= k; v = self.bits >> self.n; self.bits &= (1 << self.n) - 1
        return v
    def next(self):
        if self.left == 0 and self.get(1): b = self.get(8)
        else:
            if self.left == 0: self.r = self.get(8); self.left = self.get(4) + 2
            b = self.win[self.r]; self.r = self.r + 1 & 255; self.left -= 1
        self.win[self.w] = b; self.w = self.w + 1 & 255
        return b
def block(f, off, bycol):
    z = Lz(f, off); out = [bytearray(16) for _ in range(16)]
    for a in range(16):
        for b in range(16): out[b if bycol else a][a if bycol else b] = z.next()
    return out
def tilemap(f, packed, w, h, table, base):
    """The whole map as rows of tile numbers."""
    rows = [bytearray(w * 16) for _ in range(h * 16)]
    for by in range(h):
        for bx in range(w):
            e = f[table + (by * w + bx) * 2] | f[table + (by * w + bx) * 2 + 1] << 8
            b = [bytes([e & 255]) * 16] * 16 if e >> 8 == 0xFF else block(packed, base + (e & 0x7FFF), e >> 15)
            for y in range(16): rows[by * 16 + y][bx * 16:bx * 16 + 16] = b[y]
    return rows
class State:
    """A console state saved by pce_trace --dump-state."""
    def __init__(self, path):
        s = open(path, 'rb').read(); w = lambda a, n: [s[a + i * 2] | s[a + i * 2 + 1] << 8 for i in range(n)]
        self.vram, self.vb = w(0, 32768), s[:65536]; self.colors = w(65536 + 512, 512)
        b = 65536 + 512 + 1024 + 40; self.ram, self.cd = s[b:b + 8192], s[b + 8192:b + 8192 + 65536]
