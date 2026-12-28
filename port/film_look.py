#!/usr/bin/env python3
"""film_look.py FILM.bin [OUT.png EVERY]   a recording of ys_film.c: what happens in it (sizes, changes, tracks), and pictures drawn from the recorded state alone"""
import os, struct, sys, numpy as np
from PIL import Image, ImageDraw
class Film:
    """book: which of the two games the opening names ("Book I & II" on the disc, which holds both; ours are two ROMs): 1, 2, or 0 = as recorded. Default: YS_BOOK, else 1"""
    TITLE = [0x3340, 0x3700, 0x3740, 0x3B00, 0x3B40]          # its five sprite pictures from left to right, 80 x 16 dots: "Book" 2-41, "I" 44-51, "&" 53-67, "II" 68-79, a line below
    def retitle(s):
        g = np.concatenate([sum(((s.vram[a + k * 16:a + k * 16 + 16].astype(int)[:, None] >> (15 - np.arange(16))) & 1) << k for k in range(4)) for a in s.TITLE], 1); line = np.array([len(set(q)) == 1 and q[0] > 0 for q in g.tolist()]); assert line.any(), "the title is not where it should be"
        w = np.where(line[:, None], 0, g); book, one, two = w[:, :43], w[:, 43:52], w[:, 68:80]; t = np.concatenate([book, one if s.book == 1 else two], 1); used = np.flatnonzero(t.any(0)); t = t[:, used[0]:used[-1] + 1]; x = (80 - t.shape[1]) // 2; q = np.where(line[:, None], g, 0); q[:, x:x + t.shape[1]] |= t
        for i, a in enumerate(s.TITLE):
            for k in range(4): s.vram[a + k * 16:a + k * 16 + 16] = ((q[:, i * 16:i * 16 + 16] >> k & 1) << (15 - np.arange(16))).sum(1)
    def __init__(s, path, book=None): s.book = (int(os.environ.get("YS_BOOK", "1")) if book is None else book) if os.path.basename(path) == "intro.bin" else 0; s.d = open(path, 'rb').read(); s.p = 0; s.vram = np.zeros(0x8000, np.uint16); s.sat = np.zeros(256, np.uint16); s.col = np.zeros(512, np.uint16)
    def __iter__(s):
        d = s.d
        while s.p + 52 < len(d):
          try:
            tag, f, prog, vce, width = struct.unpack_from('<2I2BH', d, s.p); assert tag == 0x54434950; s.p += 12; s.reg = struct.unpack_from('<20H', d, s.p); s.p += 40; s.frame, s.prog, s.vce, s.width = f, prog, vce, width
            n, = struct.unpack_from('<H', d, s.p); a = np.frombuffer(d, '<u2', n * 2, s.p + 2).reshape(-1, 2); s.col[a[:, 0]] = a[:, 1]; s.dcol = a; s.p += 2 + n * 4
            n, = struct.unpack_from('<H', d, s.p); a = np.frombuffer(d, '<u2', n * 2, s.p + 2).reshape(-1, 2); s.sat[a[:, 0]] = a[:, 1]; s.dsat = a; s.p += 2 + n * 4
            n, = struct.unpack_from('<I', d, s.p); s.p += 4; s.dvram = []
            for _ in range(n): at, c = struct.unpack_from('<2H', d, s.p); s.vram[at:at + c] = np.frombuffer(d, '<u2', c, s.p + 4); s.dvram.append((at, c)); s.p += 4 + c * 2
            n, = struct.unpack_from('<H', d, s.p); s.lines = np.frombuffer(d, '<u2', n * 4, s.p + 2).reshape(-1, 4).astype(int); s.p += 2 + n * 8; s.track = d[s.p]; s.p += 2
          except (struct.error, IndexError, ValueError): return          # (still being written)
          if s.book and s.frame >= 812: s.retitle(); s.book = 0
          yield s
    def tiles(s): t = s.vram[:0x8000].reshape(-1, 16); return t
    def window(s):
        """the part of the line that the original shows: many scenes are narrower than the screen (128, 160, 192 of 256 dots) and stand in its middle -> first dot, dots. What the map holds beside it is never seen"""
        w = ((s.reg[11] & 0x7F) + 1) * 8; return ((s.reg[10] >> 8 & 0x7F) - 2) * 8 if s.width <= 300 else (s.width - w) // 2 - 2, w
    def crowded(s, y0):
        """the original has room for 16 sprites of 16 dots in a line, in the order of its table: (64, 242), True where a sprite is left out"""
        used = np.zeros(242, int); out = np.zeros((64, 242), bool)
        for i in range(64):
            sy, at = (int(s.sat[i * 4]) & 0x3FF) - 64 + y0, int(s.sat[i * 4 + 3]); w = 1 + (at >> 8 & 1); a, z = max(0, sy), min(242, sy + (1, 2, 4, 4)[at >> 12 & 3] * 16)
            if a < z: out[i, a:z] = used[a:z] + w > 16; used[a:z] += w
        return out
    def colours(s, im): return np.append(s.col.astype(int), int(s.col[256]) if len(s.lines) else 0)[np.where(im == 512, 512, np.where(im & 15 == 0, 0, im))]          # 512: outside of the picture: the border's colour (256); black while the chip loads
    def draw(s, sprites=True, raw=False):
        """-> (242, width) colour numbers; raw: the map without the window"""
        x0, vw = (0, 1 << 20) if raw else s.window()
        W = max(256, s.width); out = np.zeros((242, W), int); mwr = s.reg[9]; mw, mh = (32, 64, 128, 128)[mwr >> 4 & 3], (32, 64)[mwr >> 6 & 1]; row = None; ln = {int(l[0]): l[1:] for l in s.lines}; cur = (0, 0, 0xFFFF); bar = np.zeros(242, bool); bg = np.zeros((242, W), int); spr = np.zeros((242, W), int); pri = np.zeros((242, W), bool); y0 = None
        for y in range(242):
            if y in ln: cur = ln[y]
            if cur[2] == 0xFFFF: bar[y] = True; continue          # above and below the picture, or the chip loads (no line at all): the border's colour, not that of the picture's ground
            if y0 is None: y0 = y
            if not cur[2] & 0x80: continue
            r = (y + cur[1]) % (mh * 8); xs = (np.arange(W) - x0 + cur[0]) % (mw * 8); b = s.vram[(r >> 3) * mw + (xs >> 3)].astype(int); a = (b & 0xFFF) * 16 + (r & 7); a &= 0x7FFF; w0, w1 = s.vram[a].astype(int), s.vram[(a + 8) & 0x7FFF].astype(int); sh = 7 - (xs & 7); c = (w0 >> sh & 1) | (w0 >> sh + 8 & 1) << 1 | (w1 >> sh & 1) << 2 | (w1 >> sh + 8 & 1) << 3; bg[y] = np.where(c > 0, (b >> 12) * 16 + c, 0)
        hid = (np.arange(W) < x0) | (np.arange(W) >= x0 + vw)
        if not sprites: bg[:, hid] = 512; bg[bar] = 0 if raw else 512; return bg
        if y0 is not None:
            out_ = s.crowded(y0)
            for i in range(63, -1, -1):
                sy, sx, pt, at = (int(v) for v in s.sat[i * 4:i * 4 + 4]); sy, sx = (sy & 0x3FF) - 64 + y0, (sx & 0x3FF) - 32; cw, ch = 1 + (at >> 8 & 1), (1, 2, 4, 4)[at >> 12 & 3]; pt = pt >> 1 & 0x3FF
                if cw == 2: pt &= ~1
                if ch == 2: pt &= ~2
                if ch == 4: pt &= ~6
                for ty in range(ch):
                    for tx in range(cw):
                        q = pt + (ty if not at & 0x8000 else ch - 1 - ty) * 2 + (tx if not at & 0x800 else cw - 1 - tx); a = q * 64; g = s.vram[a:a + 64].reshape(4, 16).astype(int) if a + 64 <= 0x8000 else np.zeros((4, 16), int)
                        im = sum(((g[k][:, None] >> (15 - np.arange(16))) & 1) << k for k in range(4)); im = im[:, ::-1] if at & 0x800 else im; im = im[::-1] if at & 0x8000 else im; Y, X = sy + ty * 16, sx + tx * 16 + x0
                        ys = slice(max(0, -Y), max(0, min(16, 242 - Y))); xs = slice(max(0, -X), max(0, min(16, W - X)))
                        if ys.stop <= ys.start or xs.stop <= xs.start: continue
                        z = np.where(out_[i, Y + ys.start:Y + ys.stop, None], 0, im[ys, xs]); t = (slice(Y + ys.start, Y + ys.stop), slice(X + xs.start, X + xs.stop)); m = z > 0; spr[t] = np.where(m, 256 + (at & 15) * 16 + z, spr[t]); pri[t] = np.where(m, bool(at & 0x80), pri[t])
        cr = np.zeros(242, int); cur = 0xFFFF
        for y in range(242):
            if y in ln: cur = ln[y][2]
            cr[y] = 0 if cur == 0xFFFF else cur
        spr[(cr & 0x40) == 0] = 0; out = np.where((spr > 0) & (pri | (bg == 0)), spr, bg); out[:, hid] = 512; out[bar] = 512; return out
    def rgb(s, im): c = np.append(s.col.astype(int), int(s.col[256]) if len(s.lines) else 0); t = np.stack([(c >> 3 & 7), (c >> 6 & 7), (c & 7)], 1) * 255 // 7; return t[im].astype(np.uint8)
if __name__ == '__main__':
    F = Film(sys.argv[1]); shots = []; stat = {}; every = int(sys.argv[3]) if len(sys.argv) > 3 else 0
    for s in F:
        q = stat.setdefault((s.prog, s.width, s.reg[9] & 0x70), [s.frame, s.frame, 0, 0, 0, 0]); q[1] = s.frame; q[2] += sum(c for _, c in s.dvram); q[3] += len(s.dsat) > 0; q[4] += len(s.dcol) > 0; q[5] = max(q[5], len(s.lines))
        if s.track: print(f'picture {s.frame}: track {s.track}')
        if every and s.frame % every == 0: im = Image.fromarray(s.rgb(s.draw())); ImageDraw.Draw(im).text((2, 2), str(s.frame), fill=(255, 255, 0)); shots.append(im.resize((im.width // 2, 121)))
    for k, q in stat.items(): print(f'program {k[0]:02X} width {k[1]} map {k[2]:02X}: pictures {q[0]}-{q[1]}, {q[2] * 2 // 1024} KB of video memory written, sprites change in {q[3]}, colours in {q[4]} pictures, up to {q[5]} line parts')
    if shots: w = max(i.width for i in shots) + 2; o = Image.new('RGB', (w * 8, 123 * -(-len(shots) // 8))); [o.paste(i, (k % 8 * w, k // 8 * 123)) for k, i in enumerate(shots)]; o.save(sys.argv[2])
