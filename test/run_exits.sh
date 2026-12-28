#!/usr/bin/env bash
# run_exits.sh SESSION FRAMES ... : several playthroughs at once, the state log goes through a pipe
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
R=$YS_HOME/reference; S=$R/YsRecomp/games/ys/sessions; T=$YSD/test; L=$YS_HOME/log; mkdir -p $L
one() { b=(); [ -f $S/$1.brm ] && b=(--bram $S/$1.brm); p=$L/$1.pipe; rm -f $p; mkfifo $p
  $R/PCERecomp/build/pce_trace --frame --input $S/$1.txt "${b[@]}" --state-log $p $R/ys_cue/ys.cue $2 $L/$1.ppm > /dev/null 2>&1 &
  python3 $T/exits_check.py $R/ys_pce_data.bin $1 < $p; rm -f $p $L/$1.ppm; }
while [ $# -gt 1 ]; do one $1 $2 & shift 2; done; wait
