#!/usr/bin/env bash
# run_lock.sh NAME [FIRST [PASSES]]   the translated logic against ~/ys/loop/NAME.bin
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
P=$YSD/port; B=${YS_BUILD:-$YS_HOME/build}; tag=${YS_TAG:-}; O=$YS_HOME/test/lock_$1_${2:-0}$tag; mkdir -p "$O" "$YS_HOME/test/home_lock_$1_${2:-0}$tag"
python3 $P/lock_prep.py $YS_HOME/loop/$1.bin $B $O ${2:-0} ${3:-100000} || exit 1
grep -v '^#' $P/lock_skip.txt > $O/skip.txt
[ "$YS_BOOK" = 2 ] && export YS_SCENE=$(sed -n "s/^scene //p" $O/info.txt)
YS_OUT=$O YS_VARS=$B/vars.txt YS_SKIP=$O/skip.txt timeout 85 ${YS_EMU:-$HOME/emu/harness}/${MESEN:-mesenh-exlo} $YS_HOME/test/home_lock_$1_${2:-0}$tag $B/ys-snes.sfc $P/lock.lua 80 > $O/log.txt 2>&1 || { echo "exit $?"; tail -5 $O/log.txt; }
head -${LINES_MAX:-45} $O/result.txt
python3 - $O/result.txt $B/prog.sym <<'PY'
import re, sys
m = re.match(r'TRAP at (\w+):(\w+)', open(sys.argv[1]).read())
if m:
    k = int(m[1] + m[2], 16); s = sorted((int(q[1] + q[2], 16), q[3]) for l in open(sys.argv[2]) if (q := re.match(r'(\w\w):(\w{4}) (L\w+)', l)))
    print('trap in', [x for x in s if x[0] <= k][-1][1])
PY
