#!/usr/bin/env bash
# run_crowd.sh [BUILD_DIR]   Ys Book II, scene 18: the equipment window is open among several people. The icons take four of the eight colour sets for sprites; everybody one can see has to keep his colours,
# and what lies below the window has to stay black. Compared with the original's pictures, dot by dot (left over: a cursor or a window one picture earlier or later)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
P=$YSD/port; export YS_BOOK=2 YS_BUILD=${1:-$YS_HOME/ii/build} YS_TAG=_crowd JOBS=1; set -- $(grep "^ii_s18 " $P/windows2.txt | sed 's/ *#.*//')
r=$(DOTLIMIT=150 DELAYS=1,2 bash $P/run_dots.sh ii_s18 $2 11 | grep -o "[0-9]* of [0-9]* equal" | tail -1); set -- $r
[ "${1:-0}" -ge 125 ] && echo "people beside the menu: $r, right" || echo "people beside the menu: $r, WRONG"
