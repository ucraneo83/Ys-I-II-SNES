#!/usr/bin/env bash
# run_saves.sh   save, switch off, CONTINUE; change something, LOAD: is everything as it was when he saved?
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
P=$YSD/port; T=$YS_HOME/test; W="6D 2C41 2C42 2C43 2C48 2C45 2C46 2C47 2ABB 2ABC 2ABD 2ABF 2AC0 2AC1 2AC2 2AC3 2AC4 2AC5 2AC6 2ACA 2AD0 2C71 2C72 2C73 2C74 2C75 2C76"
YS_ENTRY=0 YS_SCENE=1 YS_RESET=640 YS_WATCH="$W" YS_POKE="2C41=39 2C42=30 2ABB=21 2ABF=A5 2AC0=5A 2AC1=3C 2AC2=81 2AC3=01 2AC6=42 2ACA=18 2AD0=08 2C71=02 2C72=01 2C73=03 2C74=00 2C75=15 2C76=01" \
bash $P/run_look.sh saves "125-140 up, 150-152 select, 170-172 down, 190-192 down, 210-212 down, 230-232 down, 260-262 a, 330-332 down, 370-372 a, 520-522 b, 720-723 start, 860-900 left, 920-922 select, 950-952 down, 980-982 down, 1005-1007 down, 1030-1032 a, 1090-1092 down, 1130-1132 a" "${SHOTS:-635 700 850 910 1400}" > $T/saves.out
python3 - $T/look_saves/look.txt <<'PY'
import re, sys
L = open(sys.argv[1]).read().split('\n'); r = {}
for a, b in zip(L[::2], L[1::2]): m = re.match(r'frame (\d+) scene (\d+) entry \d+ adol (\S+)', a); r[int(m[1])] = (m[2], m[3], b.split(), 'trap 0' in a)
for f, what in ((850, 'after switching off and CONTINUE'), (1400, 'after walking on and LOAD')):
    d = [f'{x} instead of {y}' for x, y in zip(r[f][2], r[635][2]) if x != y] + ([] if r[f][:2] == r[635][:2] else [f'place {r[f][:2]} instead of {r[635][:2]}']) + ([] if r[f][3] else ['stopped'])
    print(f'{what}: {"as saved" if not d else "WRONG: " + ", ".join(d)}')
print('he had walked away before:', r[910][1], 'from', r[850][1])
PY
