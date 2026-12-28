#!/usr/bin/env bash
# run_all_scenes.sh   every scene of Ys I: opens, runs, shows a picture (reference/scenes.png); after a stop the next scene goes on
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
P=$YSD/port; T=$YS_HOME/test; export P T
part() { O=$T/scenes_$1; mkdir -p $O $T/home_scenes_$1; rm -f "${O:?}"/*; a=$2; : > $O/all.txt
  while [ $a -le $3 ]; do
    YS_OUT=$O YS_VARS=$YS_HOME/build/vars.txt YS_FROM=$a YS_TO=$3 bash $YSD/port/slot.sh timeout 70 ${YS_EMU:-$HOME/emu/harness}/${MESEN:-mesenh-exlo} $T/home_scenes_$1 $YS_HOME/build/ys-snes.sfc $P/scenes.lua 65 > $O/log.txt 2>&1
    [ -s $O/scenes.txt ] || { echo "scene $a: nothing" >> $O/all.txt; a=$((a + 1)); continue; }
    cat $O/scenes.txt >> $O/all.txt; a=$(($(tail -1 $O/scenes.txt | cut -d' ' -f2) + 1))
  done; }
export -f part
printf "%s\n" "a 0 14" "b 15 29" "c 30 43" "d 44 56" | xargs -P ${JOBS:-2} -L 1 bash -c 'part $0 $1 $2'
cat $T/scenes_[abcd]/all.txt | grep 'trap true\|nothing' | while read l; do echo "$l"; python3 $P/where.py $YS_HOME/build/prog.sym $(echo "$l" | sed 's/.*trap true \([0-9A-F:]*\).*/\1/'); done
cat $T/scenes_[abcd]/all.txt | awk '{n++; if ($0 ~ /trap false/) ok++; if ($2 != $4) other = other " " $2 "->" $4; for (i = 1; i < NF; i++) if ($i == "late" && $(i+1) > m) {m = $(i+1); ms = $2}} END {print n, "scenes,", ok, "without a stop; most late frames", m, "(scene " ms "); left the scene:" other}'
python3 $P/scenes_check.py $YS_HOME/reference/ys_pce_data.bin $T/scenes_[abcd]
python3 - $T $YSD/reference/scenes.png <<'PY'
import glob, sys
from PIL import Image
f = sorted(glob.glob(sys.argv[1] + '/scenes_[abcd]/s*.png'), key=lambda x: x[-6:]); s = Image.new('RGB', (8 * 130, (len(f) + 7) // 8 * 114))
for i, x in enumerate(f): s.paste(Image.open(x).convert('RGB').resize((128, 112), 1), (i % 8 * 130, i // 8 * 114))
s.save(sys.argv[2])
PY
