#!/usr/bin/env bash
# chain.sh FIRST LAST [START]   stretches of the playthrough of Ys II again, as in round2.sh (part play); START: the saved game to begin with (default: the round's one before)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
export YS_BOOK=2 YS_BUILD=$YS_HOME/ii/build OMP_NUM_THREADS=1; P=$YSD/port; R=$YS_HOME/test/round2; S=$R/summary.txt; cd $P; ulimit -v $((1536 * 1024)); eval "$(sed -n '/^say()/p; /^stretch()/,/esac; }/p' round2.sh)"
from=${3:-ii_r$(($1 - 1))}; for n in $(seq $1 $2); do e=(LIMIT=590 YS_STUCK=2000); [ $n = 46 ] && e=(LIMIT=1000 YS_STUCK=20000 YS_FILM_END=1); env "${e[@]}" YS_MSU=$P/exp.lua YS_EXP=$(stretch $n) YS_LAST=60000 YS_AID=1 TAIL=3 bash play2.sh r$n ii_p$n $from >> $R/play.txt.c 2>&1
  L=$YS_HOME/test/play_ii_r$n/play.txt; if grep -q "the route is done" $L; then echo "$n ok" >> $R/play.done; from=ii_r$n; else say "play: stretch $n STOPPED: $(tail -1 $L | cut -c1-160)"; break; fi; done; echo "chain $1-$2 over"
