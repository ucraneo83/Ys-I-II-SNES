#!/usr/bin/env bash
# the walking rule against recorded playthroughs of the first field
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
R=$YS_HOME/reference; S=$R/YsRecomp/games/ys/sessions; T=$YSD/test; L=$YS_HOME/log; mkdir -p $L
one() { b=(); [ -f $S/$1.brm ] && b=(--bram $S/$1.brm)
  $R/PCERecomp/build/pce_trace --frame --input $S/$1.txt "${b[@]}" --state-log $L/$1.st $R/ys_cue/ys.cue $2 $L/$1.ppm > /dev/null 2>&1
  python3 $T/walk_check.py $R/ys_pce_data.bin $L/$1.st $2; rm -f $L/$1.st $L/$1.ppm; }
one ${1:-session_20261020_221359} ${2:-11195} & one ${3:-session_20261021_214858} ${4:-14000} & one ${5:-session_20261021_235328} ${6:-14000} & wait
