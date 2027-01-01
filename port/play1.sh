#!/usr/bin/env bash
# play1.sh [FIRST [LAST]]   the scripted player through Ys I, from NEW GAME to the ending: every stretch goes on from the saved game of the one before (runs y_NAME in ~/ys/test). Stops at the first one that does not get through; play1.sh NAME goes on there.
# Aids, said in the logs: his life is kept full; at the beginning of a stretch his experience is raised to what a player has there, his gold for the first shops (port/exp.lua)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
export YS_BOOK=1 YS_BUILD=${YS_BUILD:-$YS_HOME/build} OMP_NUM_THREADS=1 JOBS=1; P=$YSD/port; R=$YS_HOME/test/play1; mkdir -p $R; cd $P; ulimit -v $((1536 * 1024))
W="a2:0:0 a3:110:700 b1:380:0 c1:480:0 c2:560:0 c3:565:900 d1:710:0 e1:965:0 f1:1010:0 g1:1010:0 g2:1110:0 g3:1610:0 h1:2150:0 h2:2150:0 i1:2150:0 j1:2150:0 k1:2160:0 k2:2200:0 k3:2200:0 l1:2200:0 l2:2200:0 l3:3525:0 l4:3525:0 l5:4275:0 l6:4290:0 m1:4320:0 m2:4320:0 m3:5320:0 n1:5330:0 n2:5390:0 n3:5460:0 n4:5540:0 o1:5550:0 o2:5620:0 p1:5710:0 p2:7855:0 p3:7855:0 p3b:10070:0 p4:10070:0"
first=${1:-a2}; last=${2:-p4}; on=; from=new; [ $first = a2 ] && : > $R/done.txt; C=$(python3 -c "import zlib,sys; print('%08X' % zlib.crc32(open(sys.argv[1],'rb').read()))" $YS_BUILD/ys-snes.sfc); echo "== $(date '+%F %H:%M') build $C, from $first" | tee -a $R/done.txt
for w in $W; do IFS=: read n e g <<< "$w"; if [ -z "$on" ]; then [ $n = $first ] && on=1 || { from=y_$n; continue; }; fi
  [ $n = p4 ] && export YS_LIFE=250      # the last fight: eight fireballs of 20 in one picture are more than he has, and this player does not step aside
  YS_MSU=${YS_LUA:-$P/exp.lua} YS_EXP=$e YS_GOLD=$g YS_LAST=60000 YS_AID=1 YS_STUCK=2000 LIMIT=${LIMIT:-590} TAIL=1 bash run_play.sh y_$n $n $from > $R/$n.txt 2>&1; L=$YS_HOME/test/play_y_$n/play.txt
  if grep -q "the route is done" $L; then echo "$(date +%H:%M) $C $n ok: $(tail -1 $L | cut -c1-140)$([ -n "$(bash lacks_check.sh play_y_$n)" ] && echo "   missing pieces LOOK")" | tee -a $R/done.txt; from=y_$n; else echo "$n STOPPED: $(tail -2 $L | cut -c1-200 | tr '\n' '/')"; exit 1; fi; [ $n = $last ] && break; done; date
grep -l "TRAP\|RUNAWAY\|no colour set" $YS_HOME/test/play_y_*/play.txt | sed 's/^/LOOK: /'; echo "chain over: $(grep -c "$C [a-z0-9]* ok" $R/done.txt) stretches on $C"
