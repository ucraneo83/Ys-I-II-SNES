#!/usr/bin/env bash
# run_film.sh NAME FROM TO [SESSION]   record a cutscene of the original (ys_film.c) -> ~/ys/film/NAME.bin; without a session nobody presses a button. A recording that is there stays: port/record_all.sh puts it into old/ first
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
R=$YS_HOME/reference; P=$R/PCERecomp; T=$YSD/port; O=$YS_HOME/film; S=$R/YsRecomp/games/ys/sessions; mkdir -p $O; [ -s $O/$1.bin ] && { echo "$O/$1.bin is there already, nothing recorded"; exit 1; }
if [ ! -x $O/ys_film ] || [ $T/ys_film.c -nt $O/ys_film ]; then nice gcc -O2 -march=native -w -I$P/runtime -I$P/tools/trace $T/ys_film.c $P/tools/trace/pce_trace.c $(find $P/runtime -name '*.c') $P/tools/trace/input_script.c $P/tools/trace/profiler.c -lm -o $O/ys_film || exit 1; fi
b=(); [ -n "$4" ] && { b=(--input $S/$4.txt); [ -f $S/$4.brm ] && b+=(--bram $S/$4.brm); }
YS_FILM="$2 $3 $O/$1.bin" nice $O/ys_film --frame "${b[@]}" $R/ys_cue/ys.cue $(($3 + 1)) $O/x.ppm | grep -v "^$" | tail -${TAIL:-12}
