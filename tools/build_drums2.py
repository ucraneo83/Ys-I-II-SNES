#!/usr/bin/env python3
"""build_drums2.py SRC DRUMS TIMING LOGS BUILD PIECE ...   the sounds of Ys II with the drums of the disc's pieces (docs/DRUMS.md, "Plan for Ys II"). Every area has its own set of effects (tools/snd_sets.py says which), every piece of the disc
its drums; the chip's own pieces lie in the slot one at a time, with their own waves, so that they can play on when the area changes.
The sound chip's memory: $0A00 directory, addresses, waves and effects of the area; $2700 player (DRCODE), then its head, + $146 the correction of the clocks; $28A0 slot and drums, up to the books at $B700 (belfry: up to the bell).
BUILD/: drmem.inc (first call, without PIECES), later sound.img (the program and the first area's set), drums.bin (.len), drums.inc (tables), sndarea.inc (which block is an area's set). Never commit what it makes."""
import os, re, struct, subprocess, sys
D, R, TIMING, L, B = sys.argv[1:6]; PIECES = [int(x) for x in sys.argv[6:]]; CODE, CODELEN, SLOT, TOP, BASE = 0x2700, 0x148, 0x28A0, 0xB700, 0xE080; HEAD = CODE + CODELEN
if not PIECES: open(B + '/drmem.inc', 'w').write(f'.DEFINE TWO 1\n.DEFINE SLOTAT ${SLOT:04X}\n.DEFINE DRCODE ${CODE:04X}\n.DEFINE DRHEAD ${HEAD:04X}\n'); sys.exit(0)
code, extra, driver = (open(f'{B}/{n}.bin', 'rb').read() for n in ('drumcode', 'extra', 'driver')); assert len(code) <= CODELEN - 2, f'{len(code)} bytes of the player'; assert len(extra) <= 0x100, f'{len(extra)} bytes of extra.spc'; assert len(driver) <= 0x800, f'{len(driver)} bytes of program'
AREAS = range(0x34, 0x51, 2); lists = {f: tuple(open(f'{L}/areas/{f:02X}.tab').read().split('\n')[1].split()) for f in AREAS}; lists[0x46] += ('BELL',); sets = list(dict.fromkeys(lists[f] for f in AREAS)); C = L + '/sets_drums'; os.makedirs(C, exist_ok=True); blocks = []; names = []
def block(name, to, data): data += bytes(-len(data) % 3); blocks.append(struct.pack('<HBHB', len(data) // 3 + 1, 0, to, 0) + data); names.append(name); return len(blocks) - 1
conv = D + '/port/snd_conv.py'; data = []; MUSIC = sorted({int(x, 16) for s in sets for x in s if x != 'BELL' and int(x, 16) < 0x12}); fx = lambda s: [x for x in s if x != 'BELL' and int(x, 16) >= 0x12]
todo = [(f'{C}/own_{n:02X}.bin', {'YS_SNDONLY': f'{n:X}', 'YS_OWN': f'{SLOT:X}'}) for n in MUSIC] + [(f'{C}/{"_".join(fx(s))[:200]}.bin', {'YS_SNDONLY': ' '.join(fx(s)), 'YS_STORE': f'{CODE:X}'}) for s in sets]; todo = [t for t in dict((n, (n, e)) for n, e in todo).values() if not os.path.exists(t[0]) or os.path.getmtime(t[0]) < os.path.getmtime(conv)]
for k in range(0, len(todo), 2):                      # two at a time
    for n, j in [(n, subprocess.Popen([sys.executable, conv, L, n], env={**os.environ, **e}, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)) for n, e in todo[k:k + 2]]:
        out = j.communicate()[0]
        if j.returncode: print(out[-600:]); os.path.exists(n) and os.remove(n); sys.exit(1)
bell = None
for i, s in enumerate(sets):
    q = bytearray(open(f'{C}/{"_".join(fx(s))[:200]}.bin', 'rb').read()); assert 0x0A00 + len(q) <= CODE, f'set {i} ends at ${0xA00 + len(q):04X}'; assert not any(q[0xB4:0x200])
    for x in s:
        if x != 'BELL' and int(x, 16) < 0x12: q[0x200 + 2 * int(x, 16):0x202 + 2 * int(x, 16)] = struct.pack('<H', SLOT)          # every piece of the chip's own begins with its header at the slot
    if 'BELL' in s:                                   # its sample lies at the top of the drums' room
        g = {'__name__': 'bell'}; src = open(D + '/tools/snd_sets.py').read(); a = src.index('def bell('); z = src.index('\nsets = ', a); exec('import os, struct, sys\nD = ' + repr(D) + '\n' + src[a:z], g); w = g['bell'](bytes(q[:0x200]) + b''); smp = bytes(w[0x200:]); at = TOP - len(smp); assert len(smp) % 3 == 0; q[0xB7] = w[0xB7]; q[0xB8:0xBC] = struct.pack('<2H', at, at); bell = (i, at, smp)
    q[0xBC:0xC0] = b'\0\xC0' * 2; q[0x100:0x100 + len(extra)] = extra; data.append(bytes(q))
AREA = []                                             # an area's set in two blocks: the places of samples 48 to 62 between them belong to the drums or to the piece of the chip's own that plays on
for i, d in enumerate(data):
    AREA.append(block(f'directory of set {i}', 0x0A00, d[:0xC0])); block(f'sounds of set {i}', 0x0B00, d[0x100:])
    if i == bell[0]: block('the bell', bell[1], bell[2])          # (right behind the belfry's two)
own = [(n, open(f'{C}/own_{n:02X}.bin', 'rb').read()) for n in MUSIC]; OWNBASE = len(blocks)
for n, d in own: block(f'own piece {n:02X}, places of its waves', 0x0AC0, d[:60]); block(f'own piece {n:02X}', SLOT, d[60:])
FRONT = sorted({-(-(len(d) - 60) // 3) * 3 for n, d in own}); assert SLOT + FRONT[-1] <= TOP          # the front of a drum set in parts, so that a jingle spoils only the first: at most five
FRONT = [f for k, f in enumerate(FRONT) if k == len(FRONT) - 1 or FRONT[k + 1] > f * 1.25]; FRONT = FRONT[:1] + FRONT[1:][-5:]
when = {int(l.split()[0]): [float(x) for x in l.split()[1:]] for l in open(TIMING) if l[0] != '#'}; start_of = []; div = {n: int(open(f'{R}/{n}/div.txt').read()) & 127 for n in PIECES}
_ = [[int(x, 16) for x in re.search('Pitch' + h + r':[^\n]*\n\s*\.db ([^\n]*)', open(D + '/src/sound.spc').read())[1].replace('$', '').split(',')] for h in 'LH']; PITCH = [a | b << 8 for a, b in zip(*_)]          # the pitches the player really uses (rounded down: 17 gives 963, not 964)
for n in PIECES:
    ram = open(f'{R}/{n}/ram.bin', 'rb').read(); a0, moved, vol = [float(x) for x in open(f'{R}/{n}/meta.txt').read().split()[:3]]; start, rate, ci, total, per = when[n]; regs = {}; strokes = []; smp = {}
    for l in open(f'{R}/{n}/d.txt'):
        t, r, v = map(int, l.split()); regs[r] = v
        if r == 0x4C and v and t > 40: c = v.bit_length() - 1; strokes.append(((a0 + t / 32000 + moved / 44100 - start) * rate / 16, regs[c * 16 + 4], c, regs[c * 16], regs[c * 16 + 2] | regs[c * 16 + 3] << 8))
    use = sorted({x[1] for x in strokes}); assert len(use) <= 15
    for q in use:
        a = e = ram[0x200 + q * 4] | ram[0x201 + q * 4] << 8
        while not ram[e] & 1: e += 9
        smp[q] = ram[a:e + 9]; assert len({x[4] for x in strokes if x[1] == q}) == 1
    count = {q: sum(x[1] == q for x in strokes) for q in use}; loop, last = int(ci * per), int(total * per); ev = bytearray(); pos = 0; mark = None; out = sum(not 0 <= round(x[0]) < last for x in strokes)
    def wait(to):
        global pos
        while to - pos > 250: ev.extend((250, 0xFF, 0)); pos += 250
        d = to - pos; pos = to; return d
    for b, q, c, v, p in sorted(strokes):
        b = round(b)
        if not 0 <= b < last: continue
        if mark is None and b >= loop: ev.extend((wait(loop), 0xFF, 0)); mark = len(ev)
        ev.extend((wait(b), use.index(q) | c << 4, v))
    ev.extend((wait(last), 0xFF, 0)); end = bell[1] if n == 15 else TOP; end -= (end - SLOT) % 3; evat = end - len(ev) - 3; ev.extend((254, evat + mark & 255, evat + mark >> 8)); img = bytearray(0x10000); at = SLOT; place = {}          # (15 is the belfry's piece)
    for q in sorted(use, key=lambda q: count[q]): place[q] = at; img[at:at + len(smp[q])] = smp[q]; at += len(smp[q])
    free = evat - at; assert free >= 0, f'piece {n}: {-free} bytes too many'; assert evat > SLOT + max(len(d) - 60 for m, d in own if m in (6, 7)), f'piece {n}: a jingle would spoil its strokes'; img[evat:end] = ev; pitch = PITCH[div[n] - 10]; size = 104 * 17 if per == 17 else 59 * 30; fix = round(size * (1 - pitch / (16384 / div[n])) * 256); assert -256 <= fix < 512
    head = struct.pack('<BBHBB', len(use), int(vol), evat, 3 if vol >= 80 else 4, 0) + b''.join(struct.pack('<HHB', place[q], next(x[4] for x in strokes if x[1] == q), 0) for q in use); assert HEAD + len(head) <= SLOT; img[CODE:CODE + len(code)] = code; img[HEAD - 2:HEAD] = struct.pack('<h', fix); img[HEAD:HEAD + len(head)] = head
    start_of.append(len(blocks)); cuts = [SLOT] + [SLOT + f for f in FRONT if SLOT + f < end]
    for a, z in zip(cuts, cuts[1:]): block(f'piece {n}, front', a, bytes(img[a:z]))
    block(f'piece {n}, player and head', CODE, bytes(img[CODE:HEAD + len(head)])); a = cuts[-1]
    while a < end: z = min(end, a + 6000); block(f'piece {n}, rest', a, bytes(img[a:z])); a = z
    print(f'piece {n}: {len(strokes)} strokes ({out} outside), {len(use)} sounds, {sum(map(len, smp.values()))} bytes of samples, {len(ev)} of strokes, {free} free; loop from block {loop} to {last}; divider {div[n]}, clocks {fix}/256 a round; stream at level {int(vol)}')
start_of.append(len(blocks)); assert len(blocks) < 250, len(blocks); open(B + '/drums.bin', 'wb').write(b''.join(blocks)); open(B + '/drums.bin.len', 'w').write(' '.join(str(len(b)) for b in blocks)); lst = lambda v: ', '.join(map(str, v))
open(B + '/drums.inc', 'w').write(f'.DEFINE DRFIRST {len(own)}          ; so many pieces of the chip\'s own, two blocks each from OWNBASE on\n.DEFINE OWNBASE {OWNBASE}\n.DEFINE BELLSET {AREA[bell[0]]}         ; (the block its set begins with)\n  .db "DRUMTABLE"               ; mkrom.py looks for this\nSNDSETS:                        ; address, bank of each block\n'
    + ''.join(f'  .dw 0, 0                      ; {n}\n' for n in names) + f'OWNOF:\n  .db {lst(n for n, _ in own)}\nOWNDAM:                         ; how many parts of a set\'s front it spoils\n  .db {lst(1 + sum(len(d) - 60 > f for f in FRONT[:-1]) for _, d in own)}\nDRUMOF:\n  .db {lst(PIECES + [0])}\nDRFROM:\n  .db {lst(start_of)}\n')
open(B + '/sndarea.inc', 'w').write('SNDAREA:\n  .db ' + lst(AREA[sets.index(lists[f])] for f in AREAS) + '\n'); d = data[0] + bytes(-len(data[0]) % 3)
open(B + '/sound.img', 'wb').write(struct.pack('<2H', len(driver), 0x200) + driver + struct.pack('<2H', 0, 0x200) + struct.pack('<HB', len(d) // 3, 0) + d)
print(f'sounds: {len(driver)} bytes of program, {len(extra)} of extra; {len(sets)} sets of {min(map(len, data))} to {max(map(len, data))} bytes, {len(own)} own pieces ({', '.join(f'{n:02X} {len(d) - 60}' for n, d in own)}), front in parts at {FRONT}; {len(blocks)} blocks, {sum(map(len, blocks)) // 1024} KB; bell at ${bell[1]:04X}')
