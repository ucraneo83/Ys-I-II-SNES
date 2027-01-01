#!/usr/bin/env bash
# run_items.sh [BUILD_DIR]   Ys Book II, scene 32: "Adol gets the Silver Harmonica" is on screen beside two statues that glow and two people. Everybody one can see needs a colour set of his own; the game counts who gets
# none (SETMISS). Needs the saved game of stretch 43 of the scripted player
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
P=$YSD/port; export YS_BOOK=2 YS_BUILD=${1:-$YS_HOME/ii/build}
YS_LAST=6000 YS_AID=1 LIMIT=200 TAIL=1 bash $P/play2.sh items ii_p44 ii_r43 > /dev/null 2>&1; L=$YS_HOME/test/play_ii_items/play.txt
grep -q "TRAP" $L && { echo "people beside an item box: TRAP, WRONG"; exit 1; }; grep -q "out of time in step read 1300" $L || { echo "people beside an item box: did not get there, WRONG"; exit 1; }
m=$(tail -1 $L | grep -o "[0-9]* times a figure found no colour set" | cut -d' ' -f1); [ -z "$m" ] && echo "people beside an item box: 0 without a colour set, right" || echo "people beside an item box: $m without a colour set, WRONG"
