#!/usr/bin/env bash
# run_dots.sh NAME SESSION EVERY [FIRST [LAST]]   (pictures of run_windows.sh are used if they are there)   the field of the SNES version against the original's pictures, dot by dot
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
P=$YSD/port; R=$YS_HOME/reference; S=$R/YsRecomp/games/ys/sessions; B=${YS_BUILD:-$YS_HOME/build}; tag=${YS_TAG:-}; O=$YS_HOME/test/dots_$1$tag; L=$YS_HOME/loop/$1.pics; first=${4:-60}
mkdir -p $O $YS_HOME/test/home_dots_$1$tag $L; rm -f "${O:?}"/*
YS_CLEAN=1 python3 $P/lock_prep.py $YS_HOME/loop/$1.bin $B $O 0 100000 || exit 1
grep -v '^#' $P/lock_skip.txt > $O/skip.txt
[ "$YS_BOOK" = 2 ] && export YS_SCENE=$(sed -n "s/^scene //p" $O/info.txt)
[ -f $S/$2.brm ] && python3 $P/brm.py $S/$2.brm $O/sram.bin > /dev/null      # the saved games of that player
a=$(head -1 $O/frames.txt); z=$(tail -1 $O/frames.txt)
if [ ! -f $L/done_$3 ]; then            # the original's pictures (kept: they only depend on the recording)
  b=(); [ -f $S/$2.brm ] && b=(--bram $S/$2.brm)
  ( $R/PCERecomp/build/pce_trace --frame --input $S/$2.txt "${b[@]}" --every $3 $L --every-from $a $R/ys_cue/ys.cue $z $L/last.ppm > /dev/null 2>&1; touch $L/done_$3 ) &
fi
python3 - $O $3 $first ${DELAYS:-1} ${5:-100000} <<'PY'
import sys
O, every, first = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); D = [int(x) for x in sys.argv[4].split(',')]; f = [int(x) for x in open(O + '/frames.txt')]
# pass i ends with the state at the start of pass i + 1; it is on screen in the next frame or two: take the neighbours too
open(O + '/shots.txt', 'w').write('\n'.join(str(i) for i in range(first, min(len(f), int(sys.argv[5]))) if any((f[i] + d) % every == 0 for d in D)))
PY
YS_DRAW=1 YS_OUT=$O YS_VARS=$B/vars.txt YS_SKIP=$O/skip.txt bash $P/slot.sh timeout ${DOTLIMIT:-240} ${YS_EMU:-$HOME/emu/harness}/${MESEN:-mesenh-exlo} $YS_HOME/test/home_dots_$1$tag $B/ys-snes.sfc $P/lock.lua $((${DOTLIMIT:-240} - 5)) > $O/log.txt 2>&1 || { echo "exit $?"; tail -3 $O/log.txt; exit 1; }
wait; head -1 $O/result.txt; if grep -q "TRAP\|too long" $O/result.txt; then grep -m1 "^at \|TRAP" $O/result.txt; python3 $P/where.py $B/prog.sym $(grep -m1 "^at " $O/result.txt | cut -c4-); python3 $P/stack.py $B/prog.sym $(cat $O/stack.txt); fi
python3 $P/dots_check.py $O $L $YSD/reference/dots_$1$tag.png ${DELAYS:-1}
