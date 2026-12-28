#!/usr/bin/env bash
# run_wide.sh   the screen of the copyrights, on both cartridges, dot by dot and colour by colour against the console's
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
T=$YSD/test; F=$YS_HOME/film
for q in "intro $YS_HOME/build $F/intro.bin 1" "two0 $YS_HOME/ii/build $F/b2/intro.bin 0"; do set -- $q; B=${YS_BUILD:-$2}; O=$YS_HOME/test/wide_$1; mkdir -p $O/home; rm -f "${O:?}"/*.png "${O:?}"/*.txt
  YS_OUT=$O YS_SYM=$B/prog.sym YS_STAGE=0 YS_EVERY=20 YS_A=1420 YS_B=2000 timeout 200 nice ${YS_EMU:-$HOME/emu/harness}/mesenh-exlo $O/home $B/ys-snes.sfc $T/film.lua 190 > $O/log.out 2>&1 || tail -2 $O/log.out
  echo "== $1"; python3 $T/wide_check.py $O $3 201 $T/../reference/wide_$1.png | tail -${TAIL:-8}; done
