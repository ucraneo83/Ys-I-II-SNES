#!/usr/bin/env bash
# run_loop.sh SESSION FROM TO NAME   the original's RAM per pass of the main loop -> ~/ys/loop/NAME.bin
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
set -uo pipefail
R="$YS_HOME/reference"; T=$YSD/port; P="$R/PCERecomp"; O="$YS_HOME/loop"; S="$R/YsRecomp/games/ys/sessions"
mkdir -p "$O"
if [ ! -x "$O/ys_loop" ] || [ $T/ys_loop.c -nt "$O/ys_loop" ]; then
  gcc -O3 -march=native -flto=auto -w -I"$P/runtime" -I"$P/tools/trace" $T/ys_loop.c "$P/tools/trace/pce_trace.c" $(find "$P/runtime" -name '*.c') "$P/tools/trace/input_script.c" "$P/tools/trace/profiler.c" -lm -o "$O/ys_loop" || exit 1
fi
b=(); [ -f "$S/$1.brm" ] && b=(--bram "$S/$1.brm")
"$O/ys_loop" --frame --input "$S/$1.txt" "${b[@]}" --loop-from $2 --loop-to $3 --loop-out "$O/$4.bin" "$R/ys_cue/ys.cue" $3 "$O/$4.ppm" 2>&1 | tail -1
ls -la "$O/$4.bin"
