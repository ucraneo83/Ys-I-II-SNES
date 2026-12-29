#!/usr/bin/env python3
"""snes9x_save.py ROM VARS SAVE.srm ...   (YS_BOOK=1|2) saved games in the Snes9x of RetroArch: goes on from each battery memory (made in Mesen by run_play.sh), walks, saves from the menu, is switched off and on again with
what Snes9x would write to its .srm, and goes on once more: same scene, cell, level, gold, experience and all flags? Then the same with one broken byte in every saved game: that must NOT go on as before"""
import ctypes as C, os, sys
rom, vars_, saves = sys.argv[1], sys.argv[2], sys.argv[3:]; V = {l.split()[0]: int(l.split()[1]) for l in open(vars_)}; here = os.path.dirname(os.path.abspath(__file__)); out = '/tmp/ys_s9save'; os.makedirs(out, exist_ok=True); wrong = 0
KEY = dict(b=0, select=2, start=3, up=4, down=5, left=6, right=7, a=8)
if os.environ.get('YS_ONE'):          # one switching on: a process of its own, so that nothing is left over
    src = open(here + '/snes9x_run.py').read(); srm, back, do = saves; sys.argv = ['x', rom, out, '1']; exec(src[:src.index('def run(n):')]); held = set()
    core.retro_set_input_state(cb(C.c_int16, (C.c_uint,) * 4, lambda port, dev, idx, i: int(port == 0 and i in held))); core.retro_get_memory_size.restype = C.c_size_t; size = core.retro_get_memory_size(0); bat = C.cast(core.retro_get_memory_data(0), C.POINTER(C.c_uint8)); d = open(srm, 'rb').read()
    assert size >= len(d) == 8192, f'battery memory of {size} bytes'; [bat.__setitem__(i, v) for i, v in enumerate(d)]
    def run(n):
        for _ in range(n): ram[0x1FFF4] = 0xA5; core.retro_run()          # (the tests' mark: no cutscenes, no title)
    def tap(k, n=20): held.add(KEY[k]); run(4); held.discard(KEY[k]); run(n)
    w = lambda n: ram[V[n]] | ram[V[n] + 1] << 8
    state = lambda: ' '.join([f'scene {ram[0x6D]}', f'cell {w("acx")},{w("acy")}', f'level {w("lv")}', f'gold {w("gold")}', f'exp {w("expl")},{w("exph")}', 'flags ' + bytes(ram[0x2ABF + i] for i in range(32)).hex()])
    run(80); tap('start', 0); way = []
    for _ in range(176):
        run(1); c = w('acx'), w('acy'), ram[V['hp']]
        if c[:2] != (0, 0) and (not way or way[-1] != c): way.append(c)
    print('way ' + ' '.join(f'{x},{y}/{h}' for x, y, h in way)); print(state())          # (where he stands from the first picture on, and his life: a monster may push him)
    if do == 'save':
        x = w('acx'), w('acy')
        for k in ('left', 'down', 'right'): held.add(KEY[k]); run(40); held.discard(KEY[k]); run(4)
        print('walked' if (w('acx'), w('acy')) != x else 'stood still'); run(120); before = bytes(bat[i] for i in range(8192)); tap('select', 44); [tap('down') for _ in range(4)]; tap('a', 72); tap('a', 96); now = bytes(bat[i] for i in range(8192)); print('slots ' + ','.join(str(i) for i in range(1, 96) if now[i * 64:i * 64 + 64] != before[i * 64:i * 64 + 64]), 'file0' if now[:64] != before[:64] else ''); print(state()); [tap('b', 30) for _ in range(3)]; run(60)          # (his place while the menu still holds the game: afterwards a monster may push him)
    open(back, 'wb').write(bytes(bat[i] for i in range(8192))); sys.exit()
def on(srm, back, do=''):
    import subprocess
    r = subprocess.run([sys.executable, __file__, rom, vars_, srm, back, do or '-'], env={**os.environ, 'YS_ONE': '1'}, capture_output=True, text=True, timeout=120); L = [l for l in r.stdout.split('\n') if l.startswith(('scene', 'walked', 'stood', 'slots', 'way'))]; assert L, r.stderr[-600:]; return L
cell = lambda s: tuple(map(int, s.split('cell ')[1].split()[0].split(','))); rest = lambda s: [q if len(q) != 64 else q[:60] + q[62:] for q in s.split() if ',' not in q or q.startswith('exp')]          # ($2ADD: how he stands, written anew whenever the game saves by itself)
for f in saves:
    a, b = out + '/a.srm', out + '/b.srm'; _, first, walk, slots, saved = on(f, a, 'save'); way, again = on(a, b)[:2]; spots = [tuple(map(int, q.split('/')[0].split(','))) for q in way.split()[1:]]; same = rest(saved) == rest(again) and cell(saved) in spots[:2]; written = slots.split()[1:] != [] and slots.split()[1] != 'file0'
    d = bytearray(open(a, 'rb').read())
    for i in range(0, 8192 - 64, 64): d[i + 20] ^= 1
    open(b, 'wb').write(d); broken = on(b, b)[1]; refused = rest(broken) != rest(saved); ok = same and written and refused; wrong += not ok
    print(f'{f.split("home_play_")[-1].split("/")[0]}: goes on at {first.split(" flags")[0]}; {walk}; {slots.strip()}; after saving at cell {cell(saved)}, off and on: ' + ('the same' + ('' if cell(again) == cell(saved) else f' (then moved: {way[:120]})') if same else f'DIFFERENT: {saved} -> {again}; {way[:160]}') + ('' if written else '; NOTHING was written') + ('; a broken file is refused' if refused else '; a broken file is taken: WRONG') + (': right' if ok else ': WRONG'), flush=True)
sys.exit(wrong > 0)
