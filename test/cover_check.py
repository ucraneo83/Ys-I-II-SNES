#!/usr/bin/env python3
"""The cover rule against the original's own pictures: cover_check.py DISC STATELOG FRAMES PPMDIR EVERY SHEET.png"""
import sys, os, struct, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../tools')
from ysarea import *
from PIL import Image
A = Area(open(sys.argv[1], 'rb').read(), 14); m, t = Map(A, 0x2D), TileSet(A, 0xC5); u = A.u; n, every = int(sys.argv[3]), int(sys.argv[5])
def looks(k):
    d = u(u(4) + k * 2); g = A.unpack(u(d + 4))
    for i, b in enumerate(A.unpack(u(d + 6)) if u(d + 6) else b''): g[i] ^= b
    out = []
    for b in (1, 0, 4, 8, 5, 9, 0xD, 0xC, 0x10, 0x14, 0x11, 0x15):
        rows = []
        for c in (b, b + 2):
            w = struct.unpack_from('<64H', g, c * 128); rows += [[sum((w[p * 16 + y] >> (15 - x) & 1) << p for p in range(4)) for x in range(16)] for y in range(16)]
        out.append(np.array(rows))
    return out, [u(u(d + 2) + 1 + i * 2) for i in range(16)]
L = {}
c3 = lambda c: (c >> 3 & 7, c >> 6 & 7, c & 7)
def bg(X, Y):
    c = m.at(X >> 3, Y >> 3); p = t.high[c] >> 4; r = c * 32; b = 7 - (X & 7); y = Y & 7
    v = sum((t.gfx[r + o + y * 2] >> b & 1) << k for k, o in ((0, 0), (1, 1), (2, 16), (3, 17))); return c3(t.pals[p][v] if v else t.pals[0][0])
def cover(hide, cx, cy, ox, oy):
    for k in range(4):
        for i in range(2):
            c = m.at(cx + i, cy - 2 + k)
            if t.flags[c] & 7 < 3 - k: continue
            for r in range(8):
                for b in range(8):
                    x, y = (cx + i) * 8 + b - ox, (cy - 2 + k) * 8 + r - oy
                    if t.shape[c * 8 + r] >> (7 - b) & 1 and 0 <= x < 16 and 0 <= y < 32: hide[y, x] = True
rec = os.path.getsize(sys.argv[2]) // n; f = open(sys.argv[2], 'rb'); prev = None; res = dict(clear=0, clear_bad=0, covered=0, covered_bad=0, no_rule_bad=0, skipped=0); sheet = []; badl = []
for i in range(1, n + 1):
    r = f.read(rec); cur = r[:0x2000]
    if prev is not None and i % every == 0 and os.path.exists(f'{sys.argv[4]}/q{i:06d}.ppm'):
        r = prev; w = lambda a: r[a - 0x2000] | r[a - 0x1FFF] << 8; x, a = r[0x75], r[0x76]
        if (r[0xC59], r[0xC5A], r[0xC5D], r[0x6D]) == (8, 8, 0x45, 1) and x < 0x30 and a < 64 and r[0x3E] == 0 and r[0xEF8 + a] < 16:
            sx, sy = (r[0xF78 + a] | r[0xFB8 + a] << 8), (r[0xFF8 + a] | r[0x1038 + a] << 8); X = w(0x2063) * 8 + r[0xC3B] + sx; Y = w(0x2065) * 8 + r[0xC3C] + sy - 16
            k = (r[0xC71] != 255) + 2 * (r[0xC72] != 255); L.setdefault(k, None) or L.__setitem__(k, looks(k)); pics, pal = L[k]
            others = [j for j in range(64) if j != a and r[0xEB6 + j] & 0x80 and r[0xF38 + j] & 0x2B != 0x22 and not r[0xF38 + j] & 8 and abs((r[0xF78 + j] | r[0xFB8 + j] << 8) - sx) < 48 and abs((r[0xFF8 + j] | r[0x1038 + j] << 8) - sy) < 48 and r[0xEB6 + j] != 0]
            im = np.round(np.array(Image.open(f'{sys.argv[4]}/q{i:06d}.ppm').convert('RGB'))[11 + sy:43 + sy, 4 + sx:28 + sx] / 255 * 7).astype(int)
            back = np.array([[bg(X + q - 4, Y + p) for q in range(24)] for p in range(32)]) if im.shape == (32, 24, 3) else None
            if others or back is None or (back[:, :4] != im[:, :4]).any() or (back[:, 20:] != im[:, 20:]).any(): res['skipped'] += 1
            else:
                pose = r[0xEF8 + a]; pic = pics[(pose >> 2) * 3 + (0, 1, 0, 2)[pose & 3]]; hide = np.zeros((32, 16), bool); dl = r[0xB3F + x]; d = r[0xB0F + x] & 3
                cx, cy = (X - DX[d] * (8 - dl if dl else 0)) >> 3, (Y + 16 - DY[d] * (8 - dl if dl else 0)) >> 3
                cover(hide, cx, cy, X, Y)
                if dl: cover(hide, cx + DX[d], cy + DY[d], X, Y)
                lay = lambda h: np.where(((pic > 0) & ~h)[..., None], np.array([c3(c) for c in pal])[pic], back[:, 4:20])
                e = lay(hide); wrong = int((e != im[:, 4:20]).any(-1).sum()); hid = int(((pic > 0) & hide).sum()); key = 'covered' if hid else 'clear'; res[key] += 1
                if wrong: res[key + '_bad'] += 1; badl.append((wrong, i, hid))
                if hid and (lay(np.zeros_like(hide)) != im[:, 4:20]).any(): res['no_rule_bad'] += 1
                if hid > 40 and len(sheet) < 8: sheet.append(np.hstack([im[:, 4:20], e]))
    prev = cur
print(res, sorted(badl, reverse=True)[:8])
if sheet: Image.fromarray((np.hstack(sheet) * 36).astype(np.uint8)).resize((len(sheet) * 32 * 4, 128), 0).save(sys.argv[6])
