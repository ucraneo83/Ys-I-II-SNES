#!/usr/bin/env python3
"""Put the data behind the program and set size and checksum: mkrom.py PROGRAM.sfc DATA.bin DATA2.bin SOUND.img STREAM.bin FILM.bin OUT.sfc COMMON_SIZE
8 MB, "ExLoROM": blocks of 32 KB, 0-127 = banks $80-$FF, 128-253 = banks $00-$7D"""
import os, sys
# blocks for the CD's music: what the game leaves free of the first 4 MB, then the second 4 MB but its first block (a copy of block 0: the processor begins in bank 0)
BOOK = int(os.environ.get('YS_BOOK', '1'))          # Ys II: a program that goes on to bank $B6
MAPS = 26 if BOOK == 2 else 24                      # banks of maps and tiles, from 1 on
SNDEND = 108                                        # Ys II: the sets of sounds take the banks 96 to 107
STREAM_BANKS = list(range(MAPS + 1, 33)) + list(range(57, 64)) + list(range(80, 96)) + list(range(SNDEND, 128)) + list(range(129, 253)) if BOOK == 2 else list(range(MAPS + 1, 33)) + list(range(40, 46)) + list(range(47, 64)) + list(range(78, 96)) + list(range(98, 128)) + list(range(129, 254))
FIXED = {0, 128}                                    # block 0 comes twice
def main():
    p, d = open(sys.argv[1], 'rb').read(), open(sys.argv[2], 'rb').read(); assert len(d) <= MAPS * 0x8000, f'{len(d) / 0x8000:.1f} banks of maps'
    # banks 1-15 of the program (the translated logic) go to $A1-$AF; its common part is needed in every bank that runs it
    r = bytearray(p[:0x8000] + d).ljust(0x108000, b'\0') + bytearray(p[0x8000:0xC0000 if BOOK == 2 else 0x80000]); size = int(sys.argv[8], 16)
    for k in (2, 3, 6, 14, 22)[:5 if BOOK == 2 else 4]: r[(0x20 + k) * 0x8000:(0x20 + k) * 0x8000 + size] = r[0x21 * 0x8000:0x21 * 0x8000 + size]
    assert len(r) <= (57 if BOOK == 2 else 48) * 0x8000; r = r.ljust(0x200000, b'\0') + open(sys.argv[3], 'rb').read()      # bank $C0 on: areas and pictures for the logic
    assert len(r) <= (80 if BOOK == 2 else 78) * 0x8000, f"{len(r) / 0x8000:.1f} banks of data"; r = r.ljust(0x300000, b'\0') + open(sys.argv[4], 'rb').read()      # bank $E0 on: for the sound chip
    assert len(r) <= (SNDEND if BOOK == 2 else 98) * 0x8000, f"sounds to bank {len(r) / 0x8000:.1f}"; r = r.ljust(0x800000, b'\0'); m = open(sys.argv[5], 'rb').read()
    for i in range(0, len(m), 214 * 153): b = STREAM_BANKS[i // (214 * 153)] * 0x8000; q = m[i:i + 214 * 153]; assert not any(r[b:b + 0x8000]); r[b:b + len(q)] = q
    first = -(-len(m) // (214 * 153)); m = open(sys.argv[6], 'rb').read(); assert first + len(m) // 32768 <= len(STREAM_BANKS), 'the cutscenes do not fit'
    for i in range(0, len(m), 32768): b = STREAM_BANKS[first + i // 32768] * 0x8000; assert not any(r[b:b + 0x8000]); r[b:b + 32768] = m[i:i + 32768]
    if BOOK == 2: w = open(sys.argv[3] + '.water', 'rb').read(); b = 253 * 0x8000; assert 0 < len(w) <= 0x8000 and not any(r[b:b + 0x8000]); r[b:b + len(w)] = w      # the canal's tiles (conv_logic.py)
    if len(sys.argv) > 9:                               # the drums (tools/build_drums.py): blocks of a few KB, into the gaps of the cartridge; their places into the program's table
        q = open(sys.argv[9], 'rb').read(); size = [int(x) for x in open(sys.argv[9] + '.len').read().split()]; t = r.index(b'DRUMTABLE') + 9; assert r.count(b'DRUMTABLE') == 1; gap = {}
        for b in [*range(1, 128), *range(129, 254)]:          # what is free at the end of a bank (a few zeros at its beginning may belong to what lies before)
            z = 0x8000 - len(bytes(r[b * 0x8000:(b + 1) * 0x8000]).rstrip(b'\0')); z = min(z - 64, 0x8000)
            if z > 1500 and b not in FIXED: gap[b] = z
        at = 0; place = []
        for n, l in enumerate(size): place.append((l, n, at)); at += l
        for l, n, a in sorted(place, reverse=True):
            b = min((b for b in gap if gap[b] >= l), key=lambda b: gap[b], default=None); assert b is not None, 'no gap for the drums'; o = (b + 1) * 0x8000 - gap[b]; assert not any(r[o:o + l]); r[o:o + l] = q[a:a + l]; gap[b] -= l
            r[t + n * 4:t + n * 4 + 4] = bytes([o & 255, o >> 8 & 127 | 128, b + 128 & 255, 0])
        print(f'drums: {len(size)} blocks, {at // 1024} KB, into the gaps; {sum(gap.values()) // 1024} KB of gaps left')
    r[0x7FD5] = 0x32; r[0x7FD7] = 13; r[0x7FDC:0x7FE0] = b'\xff\xff\0\0'; r[0x400000:0x408000] = r[:0x8000]; s = sum(r) & 0xFFFF          # the header in both halves: Mesen looks in the first, others in the second
    for at in (0, 0x400000): r[at + 0x7FDC:at + 0x7FE0] = bytes([~s & 255, ~s >> 8 & 255, s & 255, s >> 8])
    open(sys.argv[7], 'wb').write(r); print(len(r) // 1024, 'KB, checksum %04X' % s)
if __name__ == '__main__': main()
