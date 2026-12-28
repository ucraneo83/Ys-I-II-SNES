#!/usr/bin/env bash
# win2.sh NAME ...   stretches of windows2.txt: record if needed, then the logic of Ys II against the original's memory
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
export YS_BOOK=2 YS_BUILD=$YS_HOME/ii/build; P=$YSD/port; W=$YS_HOME/ii/w.txt
for n in "$@"; do grep "^$n " $P/windows2.txt | sed 's/ *#.*//' > $W; [ -s $W ] || { echo "$n: not in the list"; continue; }; cp $W $P/.w2.txt; YS_WINDOWS=.w2.txt bash $P/run_windows.sh; echo "=== $n"; LINES_MAX=${LINES_MAX:-14} bash $P/run_lock.sh $n; done; rm -f $P/.w2.txt
