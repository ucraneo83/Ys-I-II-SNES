#!/usr/bin/env bash
# bt.sh [NAME ...]   build the code; only if that worked, compare the named stretches (default: the six houses) with the original
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
D=$YSD; o=$(bash $D/tools/build.sh code 2>&1); echo "$o" | tail -1; echo "$o" | tail -1 | grep -q checksum && ! echo "$o" | grep -q "direct page full" || { echo "BUILD FAILED"; exit 1; }
[ "$1" = none ] || ROWS=${ROWS:-0} bash $D/port/run_compare.sh ${*:-store clinic pim bar jeva elder} | grep "==\|equal\|after pass\|exit\|house masks\|TRAP\|long\|want" | sed "s/; [0-9]* passes from.*//" | cut -c1-110
