#!/usr/bin/env python3
"""snes9x_tour.py BOOK BUILD_DIR OUT_DIR [FIRST LAST | film SECONDS]   every scene in the Snes9x of RetroArch (libretro core, no window), with pictures to be looked at: as he stands there (a), after
walking (b), with the inventory open (c), on labelled sheets OUT_DIR/sheet_N.png. A stop of the program or a picture without anything on it is said. film: the ROM is left alone from power-on (opening, title), a picture every two seconds"""
import ctypes as C, os, sys
import numpy as np
from PIL import Image, ImageDraw
book, build, out = int(sys.argv[1]), sys.argv[2], sys.argv[3]; film = sys.argv[4:5] == ['film']; rom = build + '/ys-snes.sfc'; os.makedirs(out, exist_ok=True)
V = {k: int(v) for k, v in (l.split()[:2] for l in open(build + '/vars.txt') if len(l.split()) >= 2)}
core = C.CDLL(os.getenv('CORE', '/usr/lib/x86_64-linux-gnu/libretro/snes9x_libretro.so')); keep = []; pic = [None]; pad = set(); dirs = C.c_char_p(out.encode()); fmt = [0]
class Info(C.Structure): _fields_ = [('path', C.c_char_p), ('data', C.c_void_p), ('size', C.c_size_t), ('meta', C.c_char_p)]
def cb(res, args, f): k = C.CFUNCTYPE(res, *args)(f); keep.append(k); return k
def env(cmd, data):
    cmd &= 0xFFFF
    if cmd in (9, 31): C.cast(data, C.POINTER(C.c_char_p))[0] = dirs; return True
    if cmd == 10: fmt[0] = C.cast(data, C.POINTER(C.c_uint))[0]; return True
    return False
def video(p, w, h, pitch):
    if p: pic[0] = (np.ctypeslib.as_array(C.cast(p, C.POINTER(C.c_uint8)), (h * pitch,)).copy(), w, h, pitch)
NAMES = ['b', 'y', 'select', 'start', 'up', 'down', 'left', 'right', 'a', 'x', 'l', 'r']
core.retro_set_environment(cb(C.c_bool, (C.c_uint, C.c_void_p), env)); core.retro_set_video_refresh(cb(None, (C.c_void_p, C.c_uint, C.c_uint, C.c_size_t), video))
core.retro_set_audio_sample(cb(None, (C.c_int16, C.c_int16), lambda l, r: None)); core.retro_set_audio_sample_batch(cb(C.c_size_t, (C.c_void_p, C.c_size_t), lambda p, n: n))
core.retro_set_input_poll(cb(None, (), lambda: None)); core.retro_set_input_state(cb(C.c_int16, (C.c_uint,) * 4, lambda port, dev, i, k: int(port == 0 and k < 12 and NAMES[k] in pad))); core.retro_init()
d = open(rom, 'rb').read(); buf = C.create_string_buffer(d, len(d)); core.retro_load_game.restype = C.c_bool; assert core.retro_load_game(C.byref(Info(rom.encode(), C.cast(buf, C.c_void_p), len(d), None))), 'the core refuses the ROM'
core.retro_get_memory_data.restype = C.c_void_p; ram = C.cast(core.retro_get_memory_data(2), C.POINTER(C.c_uint8))
w16 = lambda a: ram[a] | ram[a + 1] << 8
def alive():                                      # no cutscenes and no title (the tests' mark); nothing can hurt him
    ram[0x1FFF4] = 0xA5
    if frames[0] > 60: ram[0x2C43] = 200; ram[0x2C48] = 200
frames = [0]
def run(n, *keys):
    pad.clear(); pad.update(keys)
    for _ in range(n):
        if not film: alive()
        core.retro_run(); frames[0] += 1
    pad.clear()
def shot():
    a, w, h, p = pic[0]; assert fmt[0] == 2, 'colours are not RGB565'; q = a.reshape(h, p)[:, :w * 2].copy().view('<u2').astype(int)
    return Image.fromarray(np.stack([(q >> 11) * 255 // 31, (q >> 5 & 63) * 255 // 63, (q & 31) * 255 // 31], -1).astype(np.uint8))
got = []; bad = []
if film:
    for k in range(int(sys.argv[5]) // 2): run(120); got.append((f'{k * 2 + 2} s', shot()))
else:
    first, last = (int(x) for x in (sys.argv[4:6] or (0, 47 if book == 2 else 56))); run(130)
    for s in range(first, last + 1):
        n = 57 if book == 1 else 48; core.retro_reset.argtypes = ()
        for power in (0, 1):                           # a long event (the ending in Ys II's scene 34) holds him: once more from power-on (2026-12-30: everything after it was "not entered")
            if power: core.retro_reset(); frames[0] = 0; run(400)
            l0 = w16(V['loadn']); tries = 0
            while w16(V['loadn']) == l0 and tries < 60:  # refused while an event or a text runs: close it, try again
                ram[V['scene']] = (s - 1) % n; ram[V['scene'] + 1] = 0; run(5, 'r'); run(14); tries += 1
                if w16(V['loadn']) == l0: run(4, 'a'); run(6)
            if w16(V['loadn']) != l0: break
        else: bad.append(f'scene {s}: not entered'); continue
        run(130); a = shot(); is_ = w16(V['scene']); got.append((f'{s}a' + ('' if is_ == s else f' is {is_}'), a))
        for k in ('down', 'left', 'up', 'right', 'down', 'right'): run(18, k)
        b = shot(); got.append((f'{s}b', b)); run(20); run(5, 'x'); run(50); c = shot(); got.append((f'{s}c', c))
        if book == 1 and ram[0x598]:                       # the dark mines: beside the open menu nothing may shine outside of his light (2026-12-30: enemies did)
            q = np.asarray(c.convert('L').resize((256, c.height)))[16:144].astype(int); y, x = np.mgrid[:128, :256]; ax, ay = w16(V['adx']) - w16(V['camx']), w16(V['ady']) - w16(V['camy'])
            n = int(((q > 40) & ((x - ax) ** 2 + (y - ay) ** 2 > 60 ** 2) & ~((x < 110) & (y < 76))).sum())
            if n: bad.append(f'scene {s}: {n} dots shine in the dark beside the menu')
        for _ in range(3): run(4, 'b'); run(16)
        if ram[0x5F6]: bad.append(f'scene {s}: TRAP {ram[0x5FA]:02X}:{w16(0x5F8):04X}'); break
        if np.asarray(a.convert("L"))[24:150].std() < 2: bad.append(f'scene {s}: nothing on the picture')
        if np.array_equal(np.asarray(b), np.asarray(c)): bad.append(f'scene {s}: the menu does not open (an event?)')
per, col = 24, 6
for i in range(0, len(got), per):
    g = got[i:i + per]; h = max(p.height for _, p in g); sh = Image.new('RGB', (col * 260, -(-len(g) // col) * (h + 14)), (60, 60, 60)); t = ImageDraw.Draw(sh)
    for k, (n, p) in enumerate(g): sh.paste(p.resize((256, h)) if p.width != 256 else p, (k % col * 260, k // col * (h + 14) + 12)); t.text((k % col * 260 + 2, k // col * (h + 14)), n, fill=(255, 255, 0))
    sh.save(f'{out}/sheet_{i // per:02d}.png')
print(f'Snes9x, Book {book}: {len(got)} pictures on {-(-len(got) // per)} sheets, {len(bad)} to look into; figures without a colour set {w16(0x17C90)}'); print('\n'.join(bad)); sys.exit(any('TRAP' in x or 'nothing' in x for x in bad))
