#!/usr/bin/env bash
# run_fight.sh LAST_FRAME   a simple player runs into enemies; what changes, and pictures -> reference/look_fight.png
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
O=$YS_HOME/test/look_fight; mkdir -p $O $YS_HOME/test/home_fight; rm -f "${O:?}"/*
YS_OUT=$O YS_VARS=$YS_HOME/build/vars.txt YS_LAST=$1 timeout 75 ${YS_EMU:-$HOME/emu/harness}/${MESEN:-mesenh-exlo} $YS_HOME/test/home_fight $YS_HOME/build/ys-snes.sfc $YSD/port/fight.lua 70 > $O/log.txt 2>&1 || tail -3 $O/log.txt
head -${2:-60} $O/look.txt; tail -2 $O/look.txt
python3 - $O $YSD/reference/look_fight.png <<'PY'
import glob, sys
from PIL import Image
im = [Image.open(x).convert('RGB') for x in sorted(glob.glob(sys.argv[1] + '/*.png'))]
if im:
    w, h = im[0].size; c = 3; s = Image.new('RGB', (c * (w + 4), (len(im) + c - 1) // c * (h + 4)))
    for i, x in enumerate(im): s.paste(x, (i % c * (w + 4), i // c * (h + 4)))
    s.save(sys.argv[2])
PY
