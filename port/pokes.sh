#!/usr/bin/env bash
# pokes.sh SESSION LAST "POKES"   the original plays a recorded session with story flags changed (ys_loop.c: YS_POKES) and tells the story
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
T=$YSD/port; R=$YS_HOME/reference; P=$R/PCERecomp; S=$R/YsRecomp/games/ys/sessions; O=$YS_HOME/loop; b=(); [ -f $S/$1.brm ] && b=(--bram $S/$1.brm)
if [ $T/ys_loop.c -nt $O/ys_loop ]; then gcc -O3 -march=native -flto=1 -w -I"$P/runtime" -I"$P/tools/trace" $T/ys_loop.c "$P/tools/trace/pce_trace.c" $(find "$P/runtime" -name '*.c') "$P/tools/trace/input_script.c" "$P/tools/trace/profiler.c" -lm -o $O/ys_loop 2>&1 | head -5; fi
YS_POKES="$3" YS_STORY=1 timeout ${LIMIT:-500} $O/ys_loop --frame --input $S/$1.txt "${b[@]}" --loop-from 0 --loop-to $2 $R/ys_cue/ys.cue $2 $O/x.ppm 2>/dev/null
