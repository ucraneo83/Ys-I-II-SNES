#!/usr/bin/env bash
# calm2.sh TAG SCENE LONG SHOT [BOOK]   test/calm2.lua and its table
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
B=$YS_HOME/build; [ "$5" = 2 ] && B=$YS_HOME/ii/build; O=$YS_HOME/test/calm2_$1; T=$YSD/test; mkdir -p $O/home/Saves; rm -f "${O:?}"/*.png "${O:?}"/*.txt; export YS_OUT=$O YS_VARS=$B/vars.txt YS_SYM=$B/prog.sym YS_SCENE=$2 YS_LONG=$3 YS_SHOT=$4
timeout 400 ${YS_EMU:-$HOME/emu/harness}/mesenh-exlo $O/home $B/ys-snes.sfc $T/calm2.lua 390 > $O/log 2>&1 || tail -2 $O/log; ls $O/s*.png > /dev/null 2>&1 && python3 $T/calm2_show.py $O $T/../reference/calm2_$1.png | cut -c1-420
