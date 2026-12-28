#!/usr/bin/env bash
# film_true.sh NAME FROM TO EVERY [SESSION]   pictures straight from the emulator's video output, then film_true.py
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
R=$YS_HOME/reference; P=$R/PCERecomp; T=$YSD/port; O=$YS_HOME/film; S=$R/YsRecomp/games/ys/sessions; mkdir -p $O/true_$1
[ $T/ys_film.c -nt $O/ys_film ] && { nice gcc -O2 -march=native -w -I$P/runtime -I$P/tools/trace $T/ys_film.c $P/tools/trace/pce_trace.c $(find $P/runtime -name '*.c') $P/tools/trace/input_script.c $P/tools/trace/profiler.c -lm -o $O/ys_film || exit 1; }
b=(); [ -n "$5" ] && { [ -f $O/$5.txt ] && S=$O; b=(--input $S/$5.txt); [ -f $S/$5.brm ] && b+=(--bram $S/$5.brm); }
if ! ls $O/true_$1/*.ppm > /dev/null 2>&1; then YS_LOG=$YS_LOADS YS_FILM="$(($3 + 9)) $(($3 + 9)) $O/x.bin" nice $O/ys_film --frame "${b[@]}" --every $4 $O/true_$1 --every-from $2 $R/ys_cue/ys.cue $(($3 + 1)) $O/x.ppm > /dev/null 2>&1; rm -f $O/x.bin $O/x.ppm; fi
echo "$1: $(ls $O/true_$1 | wc -l) pictures of the emulator"; cd $T; python3 film_true.py $O/$1.bin $O/true_$1 ../reference/film_true_$1.png
