#!/usr/bin/env bash
# run_cover.sh SESSION FRAMES EVERY : the cover rule against the original's pictures
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
R=$YS_HOME/reference; S=$R/YsRecomp/games/ys/sessions; T=$YSD/test; L=$YS_HOME/log; mkdir -p $L/$1
b=(); [ -f $S/$1.brm ] && b=(--bram $S/$1.brm)
$R/PCERecomp/build/pce_trace --frame --input $S/$1.txt "${b[@]}" --state-log $L/$1.st --every $3 $L/$1 $R/ys_cue/ys.cue $2 $L/$1.ppm > /dev/null 2>&1
python3 $T/cover_check.py $R/ys_pce_data.bin $L/$1.st $2 $L/$1 $3 $YSD/reference/cover_$1.png; rm -rf $L/$1 $L/$1.st $L/$1.ppm
