#!/usr/bin/env bash
# run_hot.sh FROM TO ["KEYS"]   (YS_LATE=1: only frames that came late)   the routines that take the most instructions between two frames
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
T=${YS_TAG:-}; O=$YS_HOME/test/hot$T; mkdir -p $O $YS_HOME/test/home_hot$T      # YS_ROM, YS_TAG: another ROM at the same time
YS_VARS=$YS_HOME/build/vars.txt YS_OUT=$O YS_FROM=$1 YS_TO=$2 YS_KEYS="${3:-}" timeout 60 ${YS_EMU:-$HOME/emu/harness}/${MESEN:-mesenh-exlo} $YS_HOME/test/home_hot$T ${YS_ROM:-$YS_HOME/build/ys-snes.sfc} $YSD/port/hot.lua 55 > $O/log.txt 2>&1 || tail -3 $O/log.txt
python3 - $O/hot.txt $YS_HOME/build/prog.sym $(cat $O/frames.txt) <<'PY'
import re, sys
from bisect import bisect_right
from collections import Counter
s = sorted((int(m[1] + m[2], 16) | (0x800000 if m[1][0] < '8' else 0), m[3]) for l in open(sys.argv[2]) if (m := re.match(r'(\w\w):(\w{4}) (\S+)$', l.strip())) and not m[3].startswith('_') and '@' not in m[3])
k = [x[0] for x in s]; com = next(v & 0xFFFF for v, n in s if n == 'RunLogic') + 8; c = Counter(); t = 0
for l in open(sys.argv[1]):
    a, n = l.split(); a = int(a, 16); n = int(n) * 7; b = a >> 16
    if b in (0xA2, 0xA3, 0xA6, 0xAE) and a & 0xFFFF < com: a = 0xA10000 | a & 0xFFFF
    j = bisect_right(k, a) - 1; o = a - s[j][0]; c[s[j][1] + (f' +{o:X}' if o > 0x300 else '')] += n; t += n
print('%d frames, %.0f instructions per frame' % (int(sys.argv[3]), t / max(1, int(sys.argv[3]))))
for n, v in c.most_common(28): print(f'{v / t * 100:5.1f}% {v / max(1, int(sys.argv[3])):8.0f}  {n}')
g = Counter()
for n, v in c.items(): g[re.match(r"L(80|81|82|83|A\w\w)_", n)[0] if re.match(r"L(80|81|82|83|A\w\w)_", n) else "ours"] += v
print("by part:", ", ".join(f"{n} {v / max(1, int(sys.argv[3])):.0f}" for n, v in g.most_common()))
PY
