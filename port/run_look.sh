#!/usr/bin/env bash
# run_look.sh NAME "KEYS" "FRAMES"   pictures of a played stretch -> ~/ys/test/look_NAME and reference/look_NAME.png
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
O=$YS_HOME/test/look_$1; mkdir -p $O $YS_HOME/test/home_look_$1; rm -f "${O:?}"/*
[ -n "$YS_KEEP" ] || rm -f "$YS_HOME/test/home_look_${1:?}/Saves/ys-snes.srm"      # no saved games, unless YS_KEEP=1
YS_OUT=$O YS_VARS=$YS_HOME/build/vars.txt YS_KEYS="$2" YS_SHOTS="$3" timeout 60 ${YS_EMU:-$HOME/emu/harness}/${MESEN:-mesenh-exlo} $YS_HOME/test/home_look_$1 $YS_HOME/build/ys-snes.sfc $YSD/port/look.lua 55 > $O/log.txt 2>&1 || { echo "exit $?"; tail -3 $O/log.txt; }
cat $O/look.txt
python3 - $O $YSD/reference/look_$1.png <<'PY'
import glob, sys
from PIL import Image
f = sorted(glob.glob(sys.argv[1] + '/*.png')); im = [Image.open(x).convert('RGB') for x in f]
if im:
    w, h = im[0].size; c = min(3, len(im)); s = Image.new('RGB', (c * (w + 4), (len(im) + c - 1) // c * (h + 4)))
    for i, x in enumerate(im): s.paste(x, (i % c * (w + 4), i // c * (h + 4)))
    s.save(sys.argv[2]); print(len(im), 'pictures', im[0].size)
PY
t=$(sed -n 's/.*trap 1 at \([0-9A-F:]*\).*/\1/p' $O/look.txt | head -1); [ -n "$t" ] && python3 $YSD/port/where.py $YS_HOME/build/prog.sym $t
s=$(sed -n 's/^trap in frame.*stack //p' $O/look.txt); [ -n "$s" ] && python3 - $YS_HOME/build/prog.sym $s <<'PY'
import re, sys
s = sorted((int(m[1] + m[2], 16), m[3]) for l in open(sys.argv[1]) if (m := re.match(r'(\w\w):(\w{4}) ([LF]\w+)$', l.strip()))); b = [int(x, 16) for x in sys.argv[2:]]
for k in range(len(b) - 1):                       # words that look like return addresses into the logic
    a = b[k] | b[k + 1] << 8
    for bank in (0xA1, 0xA2, 0xA6, 0xAE):
        c = [x for x in s if x[0] <= (bank << 16 | a) and x[0] >> 16 == bank]
        if a >= 0x8000 and c and (bank << 16 | a) - c[-1][0] < 12: print(f'  stack +{k}: {a:04X} {c[-1][1]} +{(bank << 16 | a) - c[-1][0]}', end='')
print()
PY
