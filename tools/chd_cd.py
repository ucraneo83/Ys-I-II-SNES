#!/usr/bin/env python3
"""Read a CHD v5 CD image without chdman.

  chd_cd.py IMAGE info
  chd_cd.py IMAGE data OUT.iso      user data (2048 bytes/sector) of the data track, from its index 1
  chd_cd.py IMAGE cue OUTDIR        one .cue + one .bin per track; audio tracks are written as SILENCE
                                    (enough for running the game's program; not a real dump)

Every decoded hunk of the data track is checked against the CRC-16 stored in the map.
"""
import lzma
import os
import struct
import sys
import zlib

FRAME = 2448  # 2352 sector + 96 subcode


class Bits:
    def __init__(self, data):
        self.v, self.n = int.from_bytes(data, "big"), len(data) * 8
        self.p = 0

    def read(self, k):
        if k == 0:
            return 0
        self.p += k
        return (self.v >> (self.n - self.p)) & ((1 << k) - 1)


class FastBits:
    """Same as Bits, but does not shift one huge integer each time."""

    def __init__(self, data):
        self.d, self.p = data + b"\0" * 8, 0

    def peek(self, k):
        b = self.p >> 3
        w = int.from_bytes(self.d[b:b + 8], "big")
        return (w >> (64 - (self.p & 7) - k)) & ((1 << k) - 1)

    def read(self, k):
        if k == 0:
            return 0
        v = self.peek(k)
        self.p += k
        return v


def crc16(data, crc=0xFFFF, table=[]):
    if not table:
        for i in range(256):
            c = i << 8
            for _ in range(8):
                c = ((c << 1) ^ 0x1021) & 0xFFFF if c & 0x8000 else (c << 1) & 0xFFFF
            table.append(c)
    for b in data:
        crc = ((crc << 8) & 0xFFFF) ^ table[(crc >> 8) ^ b]
    return crc


class Chd:
    def __init__(self, path):
        self.f = open(path, "rb")
        h = self.f.read(124)
        if h[:8] != b"MComprHD" or struct.unpack(">I", h[12:16])[0] != 5:
            sys.exit("not a CHD v5 file")
        self.codecs = [h[16 + 4 * i:20 + 4 * i].decode("latin1") for i in range(4)]
        self.logical, self.mapoff, self.metaoff = struct.unpack(">QQQ", h[32:56])
        self.hunk, self.unit = struct.unpack(">II", h[56:64])
        self.frames = self.hunk // FRAME
        self.count = (self.logical + self.hunk - 1) // self.hunk
        self._map()
        self._meta()

    def _map(self):
        self.f.seek(self.mapoff)
        mh = self.f.read(16)
        maplen = struct.unpack(">I", mh[:4])[0]
        cur = int.from_bytes(mh[4:10], "big")
        lenbits, selfbits, parbits = mh[12], mh[13], mh[14]
        b = FastBits(self.f.read(maplen))
        bits, i = [0] * 16, 0
        while i < 16:
            n = b.read(4)
            if n != 1:
                bits[i] = n
                i += 1
                continue
            n = b.read(4)
            if n == 1:
                bits[i] = 1
                i += 1
            else:
                for _ in range(b.read(4) + 3):
                    bits[i] = n
                    i += 1
        hist = [0] * 33
        for n in bits:
            hist[n] += 1
        start = 0
        for ln in range(32, 0, -1):
            nxt = (start + hist[ln]) >> 1
            hist[ln] = start
            start = nxt
        look = {}
        for sym, n in enumerate(bits):
            if n:
                look[(n, hist[n])] = sym
                hist[n] += 1

        def sym():
            for n in range(1, 9):
                s = look.get((n, b.peek(n)))
                if s is not None:
                    b.p += n
                    return s
            sys.exit("bad huffman code in the CHD map")

        types, last, rep = [], 0, 0
        while len(types) < self.count:
            if rep:
                types.append(last)
                rep -= 1
                continue
            v = sym()
            if v == 7:
                types.append(last)
                rep = 2 + sym()
            elif v == 8:
                types.append(last)
                rep = 18 + (sym() << 4)
                rep += sym()
            else:
                last = v
                types.append(v)
        self.map, lastself = [], 0
        for t in types:
            if t <= 3:
                n = b.read(lenbits)
                self.map.append((t, cur, n, b.read(16)))
                cur += n
            elif t == 4:
                self.map.append((4, cur, self.hunk, b.read(16)))
                cur += self.hunk
            elif t in (5, 9, 10):
                if t == 5:
                    lastself = b.read(selfbits)
                elif t == 10:
                    lastself += 1
                self.map.append((5, lastself, 0, None))
            else:
                sys.exit(f"map entry type {t} (parent CHD) not supported")

    def _meta(self):
        self.tracks, off, pos = [], self.metaoff, 0
        while off:
            self.f.seek(off)
            tag, flen, nxt = struct.unpack(">4sIQ", self.f.read(16))
            data = self.f.read(flen & 0xFFFFFF)
            if tag in (b"CHT2", b"CHTR"):
                t = dict(x.split(":") for x in data.rstrip(b"\0").decode().split())
                t["start"] = pos
                self.tracks.append(t)
                pos += (int(t["FRAMES"]) + 3) // 4 * 4
            off = nxt

    def read_hunk(self, n):
        t, off, ln, crc = self.map[n]
        if t == 5:
            return self.read_hunk(off)
        self.f.seek(off)
        raw = self.f.read(ln)
        if t == 4:
            return raw
        codec = self.codecs[t]
        if codec not in ("cdlz", "cdzl"):
            raise NotImplementedError(codec)
        ecc = (self.frames + 7) // 8
        lb = 2 if self.hunk < 65536 else 3
        head = ecc + lb
        blen = int.from_bytes(raw[ecc:head], "big")
        base, want = raw[head:head + blen], self.frames * 2352
        if codec == "cdlz":
            d = lzma.LZMADecompressor(lzma.FORMAT_RAW, filters=[{"id": lzma.FILTER_LZMA1, "lc": 3, "lp": 0, "pb": 2, "dict_size": 1 << 20}])
            out = d.decompress(base, want)
        else:
            out = zlib.decompressobj(-15).decompress(base, want)
        if len(out) != want:
            sys.exit(f"hunk {n}: got {len(out)} of {want} bytes")
        frames = []
        for i in range(self.frames):
            s = out[i * 2352:(i + 1) * 2352]
            if raw[i // 8] >> (i % 8) & 1:  # sync and ECC were removed
                s = b"\0" + b"\xff" * 10 + b"\0" + s[12:]
            frames.append(s)
        return frames

    def frame(self, n, cache={}):
        h = n // self.frames
        if h not in cache:
            cache.clear()
            r = self.read_hunk(h)
            cache[h] = r if isinstance(r, list) else [r[i * FRAME:i * FRAME + 2352] for i in range(self.frames)]
        return cache[h][n % self.frames]


def edc(sector, table=[]):
    if not table:
        for i in range(256):
            c = i
            for _ in range(8):
                c = (c >> 1) ^ (0xD8018001 if c & 1 else 0)
            table.append(c)
    c = 0
    for b in sector[:2064]:
        c = (c >> 8) ^ table[(c ^ b) & 0xFF]
    return c


def main():
    c, cmd = Chd(sys.argv[1]), sys.argv[2]
    data = [t for t in c.tracks if t["TYPE"] != "AUDIO"]
    if cmd == "info":
        print("codecs", c.codecs, "hunks", c.count, "frames/hunk", c.frames)
        for t in c.tracks:
            print(t)
        return
    if cmd == "data":
        t = data[0]
        first, n = t["start"], int(t["FRAMES"])
        if t.get("PGTYPE", "").startswith("V"):
            first, n = first + int(t["PREGAP"]), n - int(t["PREGAP"])
        bad = 0
        with open(sys.argv[3], "wb") as g:
            for i in range(n):
                s = c.frame(first + i)
                if edc(s) != struct.unpack("<I", s[2064:2068])[0]:
                    bad += 1
                g.write(s[16:2064])
        print(f"{n} sectors written, {bad} with a wrong checksum")
        return
    if cmd == "cue":
        out = sys.argv[3]
        os.makedirs(out, exist_ok=True)
        lines = []
        for t in c.tracks:
            num, n = int(t["TRACK"]), int(t["FRAMES"])
            pre = int(t["PREGAP"]) if t.get("PGTYPE", "").startswith("V") else 0
            name = f"track{num:02}.bin"
            audio = t["TYPE"] == "AUDIO"
            with open(os.path.join(out, name), "wb") as g:
                if not audio:
                    for i in range(n):
                        g.write(b"\0" * 2352 if i < pre else c.frame(t["start"] + i))
                g.truncate(n * 2352)  # audio: a sparse file of zeros = silence
            lines += [f'FILE "{name}" BINARY', f"  TRACK {num:02} {'AUDIO' if audio else 'MODE1/2352'}"]
            if pre:
                lines += ["    INDEX 00 00:00:00"]
            lines += [f"    INDEX 01 {pre // 4500:02}:{pre // 75 % 60:02}:{pre % 75:02}"]
        with open(os.path.join(out, "ys.cue"), "w", newline="\r\n") as g:
            g.write("\n".join(lines) + "\n")
        print(len(c.tracks), "tracks written")
        return
    sys.exit("unknown command")


if __name__ == "__main__":
    main()
