#!/usr/bin/env python3
"""snd_sets.py SRC LOGS BUILD   the sounds of Ys II, a set per area (all together are more than the sound chip holds): port/snd_conv.py makes each set from the logs of port/snd2.sh.
BUILD/sound.img: the chip's program (src/sound.spc), then the sets, each: how many threes (2 bytes), 0, the threes. BUILD/sndarea.inc: which set an area has, where the sets lie (from $E0:8000 on)"""
import os, struct, subprocess, sys
D, L, B = sys.argv[1:4]; T = os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/tools/pvsneslib/devkitsnes/bin/'); AREAS = range(0x34, 0x51, 2); lists = {}
for f in AREAS: lists[f] = tuple(open(f'{L}/areas/{f:02X}.tab').read().split('\n')[1].split())
lists[0x46] += ('BELL',)          # the belfry: a sample of the disc besides (below)
def bell(s):
    """the bell that area $46 plays from the console's sample memory: file $47, $B000, $4E94 bytes of ADPCM (OKI, 8000 values a second) -> behind the set's data, sample 46 (command $8D in sound.spc)"""
    sys.path.insert(0, D + '/tools'); from ysmap import area_file; d = area_file(open(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/reference/ys_pce_data.bin'), 'rb').read(), 0x47)[0xB000:][:0x4E94]; step = [int(16 * 1.1 ** k) for k in range(49)]; shift = (-1, -1, -1, -1, 2, 4, 6, 8); v, i, o = 2048, 0, []
    for b in d:
        for q in (b >> 4, b & 15): z = step[i]; e = z // 8 + (z // 4 if q & 1 else 0) + (z // 2 if q & 2 else 0) + (z if q & 4 else 0); v = max(0, min(4095, v - e if q & 8 else v + e)); i = max(0, min(48, i + shift[q & 7])); o.append(v)
    m = 0; x = []
    for k, y in enumerate(o): m = y if k == 0 else m + (y - m) * .015; x.append((y - m) * .42735 * 16 / .5)          # level as beside the disc on the console (build_msu.py), without the constant part
    g = 30000 / max(map(abs, x)); vol = round(124 * .9 / g); x = [int(y * g / 2) for y in x]; x += [0] * (-len(x) % 16); a = b = 0; out = bytearray()
    assert 4 < vol < 128, vol
    for k in range(0, len(x), 16):
        best = None
        for f in range(4 if k else 1):
            for sh in range(1, 13):
                p, r, e, n = a, b, 0, []
                for t in x[k:k + 16]:
                    u = 0 if f == 0 else p + (-p >> 4) if f == 1 else 2 * p + (-3 * p >> 5) - r + (r >> 4) if f == 2 else 2 * p + (-13 * p >> 6) - r + (3 * r >> 4); q = max(-8, min(7, round((t - u) * 2 / (1 << sh)))); w = max(-16384, min(16383, (q << sh >> 1) + u)); e += (w - t) ** 2; n.append(q & 15); r, p = p, w
                    if best and e >= best[0]: break
                else: best = (e, sh << 4 | f << 2, n, p, r)
        out += bytes([best[1]] + [best[2][j] << 4 | best[2][j + 1] for j in range(0, 16, 2)]); a, b = best[3:]
    out[-9] |= 1; at = 0x0A00 + len(s); assert at + len(out) <= 0xB700 and not any(s[0xB4:0xBC]); s = bytearray(s); s[0xB7] = vol; s[0xB8:0xBC] = struct.pack('<2H', at, at); print(f'the bell: {len(o) / 8000:.2f} s, {len(out)} bytes, level {vol}'); return bytes(s + out)
sets = list(dict.fromkeys(lists[f] for f in AREAS)); C = L + '/sets'; os.makedirs(C, exist_ok=True); data = []          # the first is that of the first area: the chip gets it at the start
for i, s in enumerate(sets):
    name = f'{C}/{"_".join(s)[:200]}.bin'
    if not os.path.exists(name) or os.path.getmtime(name) < os.path.getmtime(D + '/port/snd_conv.py'):
        r = subprocess.run([sys.executable, D + '/port/snd_conv.py', L, name], env={**os.environ, 'YS_SNDONLY': ' '.join(x for x in s if x != 'BELL'), 'YS_STORE': 'B700'}, capture_output=True, text=True); print(f'set {i}:', (r.stdout.strip().split('\n') or [''])[-1][:200], flush=True)
        if r.returncode: print(r.stderr[-400:]); os.path.exists(name) and os.remove(name); sys.exit(1)
        if 'BELL' in s: q = bell(open(name, 'rb').read()); open(name, 'wb').write(q)
    data.append(open(name, 'rb').read())
os.system(f'cp {D}/src/sound.spc {B}/sound.spc'); open(B + '/slink', 'w').write('[objects]\nsound2.obj\n')
for c in ([T + 'wla-spc700', '-o', 'sound2.obj', 'sound.spc'], [T + 'wlalink', '-b', 'slink', 'driver2.bin']): subprocess.run(c, cwd=B, check=True)
d = open(B + '/driver2.bin', 'rb').read(); assert len(d) <= 0x800; img = struct.pack('<2H', len(d), 0x200) + d + struct.pack('<2H', 0, 0x200); at = []
for s in data:
    s = bytearray(s); assert not any(s[0xBC:0xC0]); s[0xBC:0xC0] = b'\0\xC0' * 2          # sample 47 = the stream's store (RING in sound.spc): its voice may be playing while this set comes
    s += bytes(-len(s) % 3); at.append(len(img)); img += struct.pack('<HB', len(s) // 3, 0) + s
open(B + '/sound.img', 'wb').write(img)
open(B + '/sndarea.inc', 'w').write('SNDAREA:\n  .db ' + ', '.join(str(sets.index(lists[f])) for f in AREAS) + '\nSNDSETS:\n' + ''.join(f'  .dw ${0x8000 + a % 0x8000:04X}, ${0xE0 + a // 0x8000:02X}\n' for a in at))
print(f'sounds: {len(d)} bytes of program, {len(sets)} sets of {min(map(len, data))} to {max(map(len, data))} bytes, {len(img) // 1024} KB together')
