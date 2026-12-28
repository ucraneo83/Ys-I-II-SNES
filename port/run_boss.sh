#!/usr/bin/env bash
# run_boss.sh NAME SCENE ENTRY "WALK" "ROOM"   (YS_FREE, YS_LAST, YS_EVERY, YS_HOLD: see boss.lua)   beat a boss; pictures -> reference/boss_NAME.png
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
O=$YS_HOME/test/boss_$1; mkdir -p $O $YS_HOME/test/home_boss_$1; rm -f "${O:?}"/*
YS_SCENE=$2 YS_ENTRY=$3 YS_WALK="$4" YS_ROOM="$5" YS_OUT=$O YS_VARS=$YS_HOME/build/vars.txt timeout 60 ${YS_EMU:-$HOME/emu/harness}/${MESEN:-mesenh-exlo} $YS_HOME/test/home_boss_$1 $YS_HOME/build/ys-snes.sfc $YSD/port/boss.lua 55 > $O/log.txt 2>&1 || { echo "exit $?"; tail -3 $O/log.txt; }
cat $O/boss.txt | cut -c1-260
python3 - $O $YSD/reference/boss_$1.png <<'PY'
import glob, sys
from PIL import Image
f = sorted(glob.glob(sys.argv[1] + '/*.png'))[-16:]; im = [Image.open(x).convert('RGB') for x in f]
if im:
    w, h = im[0].size; h = min(h, 230); c = 4; s = Image.new('RGB', (c * (w + 4), (len(im) + c - 1) // c * (h + 4)))
    for i, x in enumerate(im): s.paste(x.crop((0, 0, w, h)), (i % c * (w + 4), i // c * (h + 4)))
    s.save(sys.argv[2])
PY
