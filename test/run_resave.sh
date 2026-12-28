#!/usr/bin/env bash
# run_resave.sh [SCENE ...]   saved from the menu in a scene and gone on with: is everything there again? (Ys I; YS_BUILD: another build, YS_ROM: another ROM with the same variables)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
D=$YSD; T=$YS_HOME/test; B=${YS_BUILD:-$YS_HOME/build}; export YS_MSU=$D/test/resave.lua LIMIT=60 TAIL=2; tag=$YS_TAG
if [ -n "$YS_ROM" ]; then mkdir -p $T/rs_build; cp "$YS_ROM" $T/rs_build/ys-snes.sfc; cp $B/vars.txt $B/prog.sym $T/rs_build/; export YS_BUILD=$T/rs_build; fi
for s in ${*:-3 5 6 7 8 9 10 15 21 27 31 41 46 50 52 53 55}; do export YS_SCENE=$s; bash $D/port/run_play.sh rsa$tag resave_a new > /dev/null; bash $D/port/run_play.sh rsb$tag resave_b rsa$tag > /dev/null
python3 - $T/play_rsa$tag/resave.bin $T/play_rsb$tag/resave.bin $s <<'PY'
import sys
a, b = (open(p, 'rb').read() for p in sys.argv[1:3]); names = [(0, 1, 'scene'), (1, 41, 'sprite classes'), (41, 45, 'colours'), (45, 46, 'phase')]          # (the number of tasks changes with the menu; classes 6 and 7 may be left over from the scene in which the test began)
a, b = (bytes(0 if 1 <= i < 41 and (i - 1) % 8 >= 6 or i == 7 and False else v for i, v in enumerate(q)) for q in (a, b))
d = [f'{n} {a[x:z].hex() if z - x < 5 else ""} -> {b[x:z].hex() if z - x < 5 else ""} ({sum(p != q for p, q in zip(a[x:z], b[x:z]))} bytes)' for x, z, n in names if a[x:z] != b[x:z]]; print(f'scene {sys.argv[3]}:', 'the same after CONTINUE' if not d else 'DIFFERENT: ' + '; '.join(d))
PY
done
