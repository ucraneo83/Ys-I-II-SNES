#!/usr/bin/env bash
# scan_code.sh [SESSION ...]   which instructions of Ys I does a recording really run? -> ~/ys/loop/code/SESSION.ran (default: all 40; three at a time)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
R=$YS_HOME/reference; P=$R/PCERecomp; O=$YS_HOME/loop; S=$R/YsRecomp/games/ys/sessions; T=$YSD/port; mkdir -p $O/code; export R P O S
gcc -O3 -march=native -flto=auto -w -I"$P/runtime" -I"$P/tools/trace" -include stdlib.h $T/ys_loop.c "$P/tools/trace/pce_trace.c" $(find "$P/runtime" -name '*.c') "$P/tools/trace/input_script.c" "$P/tools/trace/profiler.c" -lm -o "$O/ys_code" || exit 1
one() { [ -s $O/code/$1.ran ] && exit; b=(); [ -f "$S/$1.brm" ] && b=(--bram "$S/$1.brm"); n=$(sed -n 's/^# frames: //p' "$S/$1.txt" | tr -d '\r'); YS_CODE=$O/code/$1.ran.tmp "$O/ys_code" --frame --input "$S/$1.txt" "${b[@]}" "$R/ys_cue/ys.cue" $n "$O/code/$1.ppm" > /dev/null 2>&1; mv $O/code/$1.ran.tmp $O/code/$1.ran; rm -f "$O/code/$1.ppm"; }
export -f one; { [ $# -gt 0 ] && printf '%s\n' "$@" || (cd $S; ls -S *.txt | sed 's/\.txt$//'); } | xargs -P 3 -I{} bash -c 'one {}'; ls $O/code/*.ran | wc -l
