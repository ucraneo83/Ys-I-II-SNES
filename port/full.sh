#!/usr/bin/env bash
# full.sh 1|2   the full test round of one book on the build that was released: stops at once if the build is another one than in release/
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
cd $YSD/port; b=$([ $1 = 2 ] && echo ii/build || echo build); n=$([ $1 = 2 ] && echo "Ys Book II" || echo "Ys Book I")
cmp $YS_HOME/$b/ys-snes.sfc "../release/$n/$n.sfc" || { echo "not the released build"; exit 1; }
[ $1 = 2 ] && bash round2.sh || bash run_round.sh
cmp $YS_HOME/$b/ys-snes.sfc "../release/$n/$n.sfc" && echo "round over, the build is still the released one"
