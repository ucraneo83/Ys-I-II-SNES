#!/usr/bin/env bash
# snd2.sh   every sound of Ys II once -> ~/ys/snd2 (Ys I's in ~/ys/snd are not touched), and how they compare with Ys I's
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
export YS_BOOK=2 YS_SNDDIR=$YS_HOME/snd2 JOBS=1 YS_SNDMAX=40000 YS_SNDAREAS="34 36 38 3A 3C 3E 40 42 44 46 48 4A 4C 4E 50"; mkdir -p $YS_SNDDIR; date +%T; bash $YSD/port/run_snd_all.sh; cat $YS_SNDDIR/areas/list | cut -c1-230; date +%T
cd $YS_SNDDIR; for f in *_*.txt; do n=${f#*_}; o=$(ls ../snd/*_$n 2>/dev/null | head -1); if [ -z "$o" ]; then echo "$n new"; elif cmp -s <(cut -d' ' -f3- $f) <(cut -d' ' -f3- $o); then echo "$n same"; else echo "$n different"; fi; done | sort | awk '{split($1, q, "."); r[$2] = r[$2]" "q[1]} END {for (k in r) print k":"r[k]}'
