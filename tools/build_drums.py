#!/usr/bin/env python3
"""build_drums.py DRUMS TIMING SLOT OUT.bin OUT.inc OUT.spc PIECE ...   the drums of the disc's pieces for the sound chip of Ys I (docs/DRUMS.md).
DRUMS/N/: ram.bin (directory at $200, samples from $400), d.txt (every write to the chip, in 1/32000 s: tools/drums/drumplay.py), meta.txt: "second of the track where d.txt begins, values at 44100 the drums were moved by, stream's level"
TIMING: timing.txt of build_stream.py. SLOT: the chip's own pieces (YS_SLOT of port/snd_conv.py).
OUT.bin: blocks for the sound chip, one behind the other, each: how many threes follow (2 bytes), 0, where to (2 bytes), 0, the data; OUT.bin.len: their lengths. OUT.inc: SNDSETS (address and bank of each block, written by mkrom.py, which
puts them into the gaps of the cartridge), DRFROM (the first block of each set), OWNOF, DRUMOF. Without PIECES: only OUT.inc's places (drmem.inc), for assembling src/drums.spc. Never commit OUT.bin."""
import os, struct, sys
D, TIMING, SLOT, BIN, INC, SPC = sys.argv[1:7]; PIECES = [int(x) for x in sys.argv[7:]]; TAIL, END = 0xB700, 0xBF00; BASE = 0xE080
s = open(SLOT, 'rb').read(); at, big, k = struct.unpack('<HHB', s[:5]); CODE = at + big + 7 & ~7; CODELEN = 0x140; HEAD = CODE + CODELEN; o = 5 + 3 * k; blocks = []; names = []
when = {int(l.split()[0]): [float(x) for x in l.split()[1:]] for l in open(TIMING) if l[0] != '#'} if PIECES else {}; code = open(SPC, 'rb').read() if os.path.exists(SPC) else b''; assert len(code) <= CODELEN, f'{len(code)} bytes of program'
def block(name, to, data, cut=6000):
    for i in range(0, len(data), cut): d = data[i:i + cut]; d += bytes(-len(d) % 3); blocks.append(struct.pack('<HBHB', len(d) // 3 + 1, 0, to + i, 0) + d); names.append(name)
if not PIECES: open(INC, 'w').write(f'.DEFINE SLOTAT ${at:04X}\n.DEFINE DRCODE ${CODE:04X}\n.DEFINE DRHEAD ${HEAD:04X}\n'); sys.exit(0)
start_of = []; size = {s[5 + 3 * j]: s[6 + 3 * j] | s[7 + 3 * j] << 8 for j in range(k)}; FRONT = [0, -(-min(size.values()) // 3) * 3, 1638, CODE - at]          # the front in three blocks: a jingle spoils only the first
for j in range(k): n, l = s[5 + 3 * j], s[6 + 3 * j] | s[7 + 3 * j] << 8; block(f'the chip\'s own piece {n:02X}', at, s[o:o + l]); o += l
own = [s[5 + 3 * j] for j in range(k)]
for n in PIECES:
    ram = open(f'{D}/{n}/ram.bin', 'rb').read(); a0, moved, vol = [float(x) for x in open(f'{D}/{n}/meta.txt').read().split()[:3]]; start, rate, ci, total, per = when[n]; regs = {}; strokes = []; smp = {}
    for l in open(f'{D}/{n}/d.txt'):
        t, r, v = map(int, l.split()); regs[r] = v
        if r == 0x4C and v and t > 40:
            c = v.bit_length() - 1; strokes.append(((a0 + t / 32000 + moved / 44100 - start) * rate / 16, regs[c * 16 + 4], c, regs[c * 16], regs[c * 16 + 2] | regs[c * 16 + 3] << 8))
    use = sorted({x[1] for x in strokes}); assert len(use) <= 15; count = {k: sum(x[1] == k for x in strokes) for k in use}
    for q in use:
        a = ram[0x200 + q * 4] | ram[0x201 + q * 4] << 8; e = a
        while not ram[e] & 1: e += 9
        smp[q] = ram[a:e + 9]; assert len({x[4] for x in strokes if x[1] == q}) == 1
    loop, last = int(ci * per), int(total * per); ev = bytearray(); pos = 0; mark = None; short = {}; lost = sum(x[0] >= last or x[0] < 0 for x in strokes)
    def wait(to):
        global pos
        while to - pos > 250: ev.extend((250, 0xFF, 0)); pos += 250
        d = to - pos; pos = to; return d
    for b, q, c, v, p in sorted(strokes):
        b = round(b)
        if not 0 <= b < last: continue
        if mark is None and b >= loop: ev.extend((wait(loop), 0xFF, 0)); mark = len(ev)
        ev.extend((wait(b), use.index(q) | c << 4, v))
    ev.extend((wait(last), 0xFF, 0)); head = 6 + 5 * len(use); evat = HEAD + head; ev.extend((254, evat + mark & 255, evat + mark >> 8))
    # where the samples go: the front, which the chip's own pieces overwrite, is filled as well as it can be (of the good ways the one with the rarest sounds); the others lie behind the strokes, on into the books of the speech
    mid = evat + len(ev); cut = 0
    while cut < 60 and mid + sum(map(len, smp.values())) > END + CODE - at - 24:          # a little too much: the ends of the longest sounds, which have faded out there, go block by block (16 values)
        q = max(use, key=lambda q: len(smp[q]) - 200 * short.get(q, 0)); b = bytearray(smp[q][:-9]); b[-9] |= 1; smp[q] = bytes(b); short[q] = short.get(q, 0) + 1; cut += 1
    if short: print(f'piece {n}: ends of the sounds shortened by blocks of 16 values:', short)
    L = [len(smp[q]) for q in use]; ways = [(sum(L[i] for i in range(len(use)) if w >> i & 1), w) for w in range(1 << len(use))]; room = CODE - at; most = max(t for t, _ in ways if t <= room); need = sum(L) - (END - mid)
    way = min((w for t, w in ways if t <= room and t >= max(need, most - 700)), key=lambda w: sum(count[use[i]] for i in range(len(use)) if w >> i & 1), default=None); assert way is not None, f'piece {n}: {need - most} bytes too many'
    place = {}; f = at; m = mid
    for i, q in enumerate(use):
        if way >> i & 1: place[q] = f; f += L[i]
        else: place[q] = m; m += L[i]
    b = TAIL; assert m <= END; img = bytearray(0x10000)
    for q in use: img[place[q]:place[q] + len(smp[q])] = smp[q]
    img[CODE:CODE + len(code)] = code; img[HEAD:evat] = struct.pack('<BBHBB', len(use), int(vol), evat, 3 if vol >= 80 else 4, 0) + b''.join(struct.pack('<HHB', place[q], next(x[4] for x in strokes if x[1] == q), 0) for q in use); img[evat:mid] = ev
    start_of.append(len(blocks)); [block(f'piece {n}, front', at + x, bytes(img[at + x:at + x + -(-(y - x) // 3) * 3])) for x, y in zip(FRONT, FRONT[1:])]; e = min(m, TAIL); block(f'piece {n}, middle', CODE, bytes(img[CODE:e + (CODE - e) % 3]))          # (threes: what is over is what lies there anyway)
    block(f'piece {n}, back', TAIL, bytes(img[TAIL:max(b, m, TAIL + 3)]))
    print(f'piece {n}: {len(strokes)} strokes ({lost} outside), {len(use)} sounds, {sum(map(len, smp.values()))} bytes of samples, {len(ev)} of strokes; front {f - at}, middle {min(m, TAIL) - CODE}, back {max(b, m) - TAIL}, {END - m if m > TAIL else TAIL - m} free; loop from block {loop} to {last}; stream at level {int(vol)}')
start_of.append(len(blocks)); assert len(blocks) < 250
open(BIN, 'wb').write(b''.join(blocks)); open(BIN + '.len', 'w').write(' '.join(str(len(b)) for b in blocks))
with open(INC, 'w') as f:
    f.write(f'.DEFINE DRFIRST {k}           ; so many blocks are pieces of the chip\'s own\n  .db "DRUMTABLE"               ; mkrom.py looks for this\nSNDSETS:                        ; address, bank of each block\n' + ''.join(f'  .dw 0, 0                      ; {n}\n' for n in names))
    f.write('OWNDAM:                         ; how many blocks of a set\'s front each of the chip\'s own pieces spoils\n  .db ' + ', '.join(str(1 + sum(size[n] > x for x in FRONT[1:3])) for n in own) + '\n')
    f.write('DRFROM:                         ; the first block of each set, and the end\n  .db ' + ', '.join(map(str, start_of)) + '\nOWNOF:                          ; the chip\'s own pieces in the order of SNDSETS\n  .db ' + ', '.join(map(str, own)) + '\nDRUMOF:                         ; the disc\'s pieces that have drums, in the order of their sets\n  .db ' + ', '.join(map(str, PIECES)) + ', 0\n')
print(len(blocks), 'blocks,', sum(map(len, blocks)), 'bytes')
