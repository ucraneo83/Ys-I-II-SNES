#!/usr/bin/env bash
# run_compare.sh [NAME...]   (YS_BUILD, YS_TAG: another build)
#   all recorded stretches (windows.txt) against the original: memory after every pass, picture every 11 frames
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
P=$YSD/port; export P T=$YS_HOME/test
one() { bash $P/run_dots.sh $1 $2 11 ${5:-40} > $T/cmp_$1$YS_TAG.out 2>&1; }
export -f one
{ echo "field session_20261020_221359 5200 7400"; sed 's/ *#.*//' $P/windows.txt; } | grep . | { [ $# -gt 0 ] && grep -E "^($(echo $* | tr ' ' '|')) " || cat; } > $T/cmp$YS_TAG.list
xargs -P ${JOBS:-3} -L 1 bash -c 'one $0 $1 $2 $3' < $T/cmp$YS_TAG.list
while read n rest; do echo "== $n: $(grep 'passes from' $T/cmp_$n$YS_TAG.out | cut -c1-150)"; grep 'after pass\|house masks\|TRAP\|trap in\|frames later\|exit\|Error' $T/cmp_$n$YS_TAG.out
  tail -n +2 $T/dots_$n$YS_TAG/result.txt | grep -v '^2F[3-7]\|^2070\|^20[EF]\|^2C3E\|^3675\|^202[01]\|^2080' | head -${ROWS:-14}; done < $T/cmp$YS_TAG.list
