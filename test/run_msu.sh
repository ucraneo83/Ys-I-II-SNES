#!/usr/bin/env bash
# run_msu.sh ROUTE:START ...   routes of the scripted player with the disc's music beside the ROM; prints every command to the MSU-1. Needs the files in ~/ys/msu (tools/build_msu.py). JOBS emulators at a time
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
T=$YSD; export T; B=${YS_BUILD:-$YS_HOME/build}; M=$YS_HOME/build_msu; export M; mkdir -p $M; rm -f "${M:?}"/ys-snes*; cp $B/ys-snes.sfc $B/vars.txt $B/prog.sym $M/; for p in $YS_HOME/msu/ys-snes*; do ln -s $p $M/; done
one() { r=${1%%:*}; YS_BUILD=$M YS_AID=1 YS_SOUNDS=1 YS_MSU=$T/test/msu.lua LIMIT=${LIMIT:-280} YS_LAST=${YS_LAST:-9500} TAIL=1 nice bash $T/port/run_play.sh m_$r $r ${1##*:} > $YS_HOME/test/msu_$r.out 2>&1
  { echo "== $r: $(tail -1 $YS_HOME/test/msu_$r.out | cut -c1-120)"; cat $YS_HOME/test/play_m_$r/msu.txt; } > $YS_HOME/test/msu_$r.txt; }
export -f one; printf '%s\n' $* | xargs -P ${JOBS:-2} -I{} bash -c 'one {}'
for a in $*; do cat $YS_HOME/test/msu_${a%%:*}.txt; done
