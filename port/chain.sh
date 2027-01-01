#!/usr/bin/env bash
# chain.sh FIRST LAST [START] [UNTIL]   the playthrough of Ys II, stretch by stretch, every one going on from the saved game of the one before; START: "new" or a saved game (default: that of the stretch before). UNTIL (HHMM): none starts
# after that; go on later with the next number. What happened, on which build, stays in ~/ys/test/round2/chain.txt; what has to be looked at (a trap, a figure without a colour set) is said at once
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
export YS_BOOK=2 YS_BUILD=${YS_BUILD:-$YS_HOME/ii/build} OMP_NUM_THREADS=1 JOBS=1; P=$YSD/port; R=$YS_HOME/test/round2; mkdir -p $R; cd $P; ulimit -v $((1536 * 1024)); eval "$(sed -n '/^stretch()/,/esac; }/p' round2.sh)"
C=$(python3 -c "import zlib,sys; print('%08X' % zlib.crc32(open(sys.argv[1],'rb').read()))" $YS_BUILD/ys-snes.sfc); from=${3:-ii_r$(($1 - 1))}; [ "$from" = new ] && : > $R/chain.txt; echo "== $(date '+%F %H:%M') build $C, from $from" | tee -a $R/chain.txt
for n in $(seq $1 $2); do [ -n "$4" ] && [ $((10#$(date +%H%M))) -ge $((10#$4)) ] && { echo "until here; go on with $n"; break; }
  e=(LIMIT=590 YS_STUCK=2000); [ $n = 46 ] && e=(LIMIT=1000 YS_STUCK=20000 YS_FILM_END=1); env "${e[@]}" YS_MSU=${YS_LUA:-$P/exp.lua} YS_EXP=$(stretch $n) YS_LAST=60000 YS_AID=1 TAIL=3 bash play2.sh r$n ii_p$n $from > $R/chain_$n.txt 2>&1
  L=$YS_HOME/test/play_ii_r$n/play.txt; echo "$(date +%H:%M) $C $n $(grep -q 'the route is done' $L && echo ok || echo STOPPED): $(tail -1 $L | cut -c1-150)$([ $n != 46 ] && grep -q 'TRAP\|RUNAWAY\|no colour set' $L && echo '   LOOK')$([ -n "$(bash lacks_check.sh play_ii_r$n)" ] && echo '   missing pieces LOOK')" | tee -a $R/chain.txt; grep -q "the route is done" $L || break; from=ii_r$n; done
echo "chain: $(grep -c "$C [0-9]* ok" $R/chain.txt) stretches on $C, $(grep -c 'LOOK$' $R/chain.txt) to look into"
