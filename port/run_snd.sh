#!/usr/bin/env bash
# run_snd.sh FIRST LAST [MAXSTEPS]   log sound numbers (hex) of the original -> ~/ys/snd/NN.txt (ys_snd.c)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
R=$YS_HOME/reference; P=$R/PCERecomp; T=$YSD/port; O=${YS_SNDDIR:-$YS_HOME/snd}; S=$R/YsRecomp/games/ys/sessions; n=session_20261021_235328; mkdir -p $O
if [ ! -x $O/ys_snd ] || [ $T/ys_snd.c -nt $O/ys_snd ]; then
  nice gcc -O3 -march=native -flto=2 -w -I$P/runtime -I$P/tools/trace $T/ys_snd.c $P/tools/trace/pce_trace.c $(find $P/runtime -name '*.c') $P/tools/trace/input_script.c $P/tools/trace/profiler.c -lm -o $O/ys_snd || exit 1
fi
YS_SND="${AT:-7300} $1 $2 ${3:-3600}" YS_SND_OUT=$O nice $O/ys_snd --frame --input $S/$n.txt --bram $S/$n.brm $R/ys_cue/ys.cue 99999 $O/x.ppm
