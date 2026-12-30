#!/usr/bin/env bash
# run_quick.sh BOOK BUILD START   L and R (src/options.asm, Quick): real buttons in a saved game (START = a run of the scripted player to go on from). Every press has to give what the original's inventory gives:
#   the next thing he owns, in its order; nothing while a window is open. quick_check.py reads the log. With a build that has no Quick the test has to fail
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
D=$YSD; export YS_BOOK=$1 YS_BUILD=$2 YS_FILM_END=1 YS_AID=1 YS_LAST=9000; R=$D/port/routes/quick$1.txt; N=${RUN:-quick$1}
{ echo "wait ${WAIT:-600}"; for a in 2ABF 2AC0 2AC1 2AC2 2AC3 2AC4 2AC5 2AC6; do echo "peek $a"; done; p() { for a in 2C76 2C75 2C74; do echo "peek $a"; done; }; p
  for k in 1 2 3 4 5 6 7 8 9 10 11 12 13 14; do echo "press r"; p; done; echo "save after_r"; for k in 1 2 3 4 5 6 7; do echo "press l"; p; done; echo "save after_l"
  echo "press select"; echo "press r"; echo "press l"; p; echo "save menu"; echo "press b"; echo "wait 60"; p; echo "press r"; p; echo "save end"; } > $R
LIMIT=${LIMIT:-150} TAIL=1 bash $D/port/run_play.sh $N quick$1 $3; python3 $D/test/quick_check.py $1 $YS_BUILD $YS_HOME/test/play_$N/play.txt
