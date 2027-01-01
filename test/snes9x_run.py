#!/usr/bin/env python3
"""snes9x_run.py ROM OUT_DIR [PIECE ...]   the ROM in the Snes9x of RetroArch (libretro core), without a window: does the CD's music come from the cartridge there, too?
Each piece is asked for at the title menu and recorded for 12 seconds (SECS); the recording is compared with the CD's own track (~/ys/msu): loudness over time in 8 bands"""
import ctypes as C, os, sys, wave
import numpy as np
rom, out = sys.argv[1:3]; pieces = [int(x) for x in sys.argv[3:]] or [3, 4, 5, 6, 7, 17, 18, 19, 29, 30, 31, 96, 100, 104]; os.makedirs(out, exist_ok=True)
core = C.CDLL(os.getenv('CORE', '/usr/lib/x86_64-linux-gnu/libretro/snes9x_libretro.so')); keep = []; sound = []; dirs = C.c_char_p(out.encode())
class Info(C.Structure): _fields_ = [('path', C.c_char_p), ('data', C.c_void_p), ('size', C.c_size_t), ('meta', C.c_char_p)]
class AV(C.Structure): _fields_ = [('w', C.c_uint), ('h', C.c_uint), ('mw', C.c_uint), ('mh', C.c_uint), ('ar', C.c_float), ('fps', C.c_double), ('rate', C.c_double)]
def cb(res, args, f): k = C.CFUNCTYPE(res, *args)(f); keep.append(k); return k
def env(cmd, data):
    if cmd & 0xFFFF in (9, 31): C.cast(data, C.POINTER(C.c_char_p))[0] = dirs; return True
    return cmd & 0xFFFF == 10
def batch(p, n): sound.append(np.ctypeslib.as_array(C.cast(p, C.POINTER(C.c_int16)), (n * 2,)).copy()); return n
core.retro_set_environment(cb(C.c_bool, (C.c_uint, C.c_void_p), env)); core.retro_set_video_refresh(cb(None, (C.c_void_p, C.c_uint, C.c_uint, C.c_size_t), lambda *a: None))
core.retro_set_audio_sample(cb(None, (C.c_int16, C.c_int16), lambda l, r: sound.append(np.array([l, r], np.int16)))); core.retro_set_audio_sample_batch(cb(C.c_size_t, (C.c_void_p, C.c_size_t), batch))
core.retro_set_input_poll(cb(None, (), lambda: None)); core.retro_set_input_state(cb(C.c_int16, (C.c_uint,) * 4, lambda *a: 0)); core.retro_init()
d = open(rom, 'rb').read(); b = C.create_string_buffer(d, len(d)); core.retro_load_game.restype = C.c_bool; assert core.retro_load_game(C.byref(Info(rom.encode(), C.cast(b, C.c_void_p), len(d), None))), 'the core refuses the ROM'
av = AV(); core.retro_get_system_av_info(C.byref(av)); core.retro_get_memory_data.restype = C.c_void_p; ram = C.cast(core.retro_get_memory_data(2), C.POINTER(C.c_uint8))
def run(n):          # no cutscenes, no title: they stop the music they are not asked for (the title goes back to the opening after 36 seconds); the game begins at once
    for _ in range(n): ram[0x1FFF4] = 0xA5; core.retro_run()
def bands(x, r):
    H = int(r * .1); W = 4096 if r > 30000 else 2048; w = np.hanning(W); f = np.fft.rfftfreq(W, 1 / r); e = [60, 150, 300, 600, 1000, 1700, 2500, 3600]; S = np.abs(np.fft.rfft(np.stack([x[i:i + W] * w for i in range(0, len(x) - W, H)]))); return np.log(np.stack([S[:, (f >= a) & (f < c)].mean(1) for a, c in zip(e, e[1:])], 1) + 1)
run(260); sound.clear(); run(300); q = np.concatenate(sound).astype(float); print(f'loudness at the title before anything is asked for: {np.sqrt((q ** 2).mean()):.0f}')
for k in range(8): ram[0x5E0 + k] = 0x80          # the title's own music off
ram[0x5FB] = (ram[0x5FB] + 1) & 7; run(30); print(f'half of the cartridge missing: {ram[0x1B75]}, MSU-1: {ram[0x1B52]}, {av.fps:.2f} pictures and {av.rate:.0f} sound values a second'); bad = 0
for n in pieces:
    ram[0x1B53] = n; ram[0x1B5B] = 3; ram[0x1B5C] = 0; ram[0x1B5A] = 1; l0 = ram[0x1B74]; sound.clear(); run(int(float(os.getenv('SECS', '12')) * 60)); s = np.concatenate(sound).reshape(-1, 2); m = s.mean(1)
    with wave.open(f'{out}/snes9x_{n}.wav', 'wb') as g: g.setnchannels(2); g.setsampwidth(2); g.setframerate(round(av.rate)); g.writeframes(s.astype('<i2').tobytes())
    o = np.fromfile(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + f'/msu/ys-snes-{n}.pcm'), '<i2', offset=8).reshape(-1, 2).astype(float).mean(1)[:44100 * 14]; A, B = bands(m, av.rate), bands(o, 44100); best = -1
    for k in range(-10, 30):
        a, c = A[max(0, -k):], B[max(0, k):]; q = min(len(a), len(c)); a, c = a[5:q - 5], c[5:q - 5]; best = max(best, (np.corrcoef((a - a.mean(0)).ravel(), (c - c.mean(0)).ravel())[0, 1], k / 10))if best != -1 else (np.corrcoef((a - a.mean(0)).ravel(), (c - c.mean(0)).ravel())[0, 1], k / 10)
    db = 20 * np.log10(np.sqrt((m ** 2).mean()) / np.sqrt((o[:len(o) * 12 // 14] ** 2).mean() + 1) + 1e-9); ok = best[0] > .8 and (ram[0x1B74] - l0) % 256 < 20; bad += not ok
    print(f'piece {n}: {"right" if ok else "WRONG"}; like the CD {best[0]:.2f}, level {db:+.1f} dB, sent again {(ram[0x1B74] - l0) % 256}', flush=True)
sys.exit(bad > 0)
