#!/usr/bin/env bash
# run_wait.sh 1|2 [BUILD]   the original waits for a picture in the middle of its logic (WaitPic in src/ys.asm): opens and closes the menus (routes w1, ii_w1) with the counters made equal; the game has to go on
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
P=$YSD/port; cd $P; export YS_LAST=8000 LIMIT=${LIMIT:-100} TAIL=1 YS_MSU=$P/../test/wait.lua
if [ "$1" = 2 ]; then export YS_BOOK=2 YS_BUILD=${2:-$YS_HOME/ii/build}; n=ii_wait; bash run_play.sh $n ii_w1 ii_r7 > /dev/null 2>&1; else export YS_BUILD=${2:-$YS_HOME/build}; n=wait; bash run_play.sh $n w1 c3 > /dev/null 2>&1; fi
awk '/made equal/ {w++} /count/ {if ($4 == last) same++; last = $4} END {print "book '$1': " w + 0 " waits, " (w > 0 && !same ? "right: the game goes on" : "WRONG: " (w ? "it stands still" : "no wait seen")); exit !(w > 0 && !same)}' $YS_HOME/test/play_$n/wait.txt
