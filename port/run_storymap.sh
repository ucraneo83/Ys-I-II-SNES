#!/usr/bin/env bash
# run_storymap.sh   rooms that change with the story (a door that stays open): loaded without and with their flags, the whole map against the disc
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
P=$YSD/port; tag=$YS_TAG; B=${YS_BUILD:-$YS_HOME/build}; O=$YS_HOME/test/storymap$tag; mkdir -p $O $YS_HOME/test/home_storymap$tag; rm -f "${O:?}"/*
cat > $O/plan.py <<'PY'
import os, sys
import os; sys.path.insert(0, os.environ['YSD'] + '/tools')
from ysscenes import *
disc = open((os.environ['YS_HOME'] + '/reference/ys_pce_data.bin'), 'rb').read(); code(Area(disc, 14), 0x6000, 1); T = scene_table(disc); O = os.path.dirname(os.path.abspath(__file__)); C = []
for i in range(57):
    f, k = T[i]; a = Area(disc, f); s = Scene(a, k); m = Map(a, s.map); base, ch = swaps(a, i, m)
    if not base and not ch: continue
    fl = sorted({c[2:] for c in ch}); states = [[]] + [[x] for x in fl] + ([fl] if len(fl) > 1 else [])
    for st in states:
        rows = [bytearray(r) for r in m.rows]; ask = {}
        for p, q in base: ask[p] = q
        for p, q, ad, bit in ch:
            if (ad, bit) in st: ask[p] = q
        for p, q in ask.items():
            b = tilemap(a.ev, a.od, 1, 1, a.u(s.map + 5) + q * 2, a.u(s.map + 7))
            for v in range(16): rows[p // m.w * 16 + v][p % m.w * 16:p % m.w * 16 + 16] = b[v]
        C.append((i, st, b''.join(map(bytes, rows))))
if sys.argv[1] == 'plan': print(' '.join(f'{i}:' + ','.join(f'{a:X}+{b:X}' for a, b in st) for i, st, _ in C))
else:
    bad = 0
    for n, (i, st, want) in enumerate(C, 1):
        p = f'{O}/map{n:02}.bin'; g = open(p, 'rb').read() if os.path.exists(p) else b''; d = sum(x != y for x, y in zip(g[3:], want)) if len(g) == len(want) + 3 and g[0] == i else -1; bad += d != 0
        if d: print(f'scene {i} with {[f"{a:X}+{b:X}" for a, b in st]}: ' + (f'{d} cells wrong' if d > 0 else 'not loaded'))
    print(f'rooms that change with the story: {len(C)} states, {bad} wrong')
PY
export YS_LIST="$(python3 $O/plan.py plan)"
for part in "1 7" "8 11" "12 99"; do set -- $part; YS_FIRST=$1 YS_LASTONE=$2 YS_OUT=$O YS_VARS=$B/vars.txt timeout 60 ${YS_EMU:-$HOME/emu/harness}/${MESEN:-mesenh-exlo} $YS_HOME/test/home_storymap$tag $B/ys-snes.sfc $P/storymap.lua 55 > $O/log.txt 2>&1 || tail -2 $O/log.txt; done      # one after the other: together it takes too long
python3 $O/plan.py check
