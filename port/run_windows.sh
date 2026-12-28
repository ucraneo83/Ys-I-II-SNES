#!/usr/bin/env bash
# run_windows.sh   records the test stretches: the original's memory per pass and its picture every 11 frames -> ~/ys/loop
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
P=$YSD/port; R=$YS_HOME/reference; S=$R/YsRecomp/games/ys/sessions; L=$YS_HOME/loop; export P R S L
one() {   # NAME SESSION FROM TO
  b=(); [ -f $S/$2.brm ] && b=(--bram $S/$2.brm); mkdir -p $L/$1.pics
  [ -s $L/$1.bin ] && [ -f $L/$1.pics/done_11 ] && { echo "$1 is there"; exit; }
  $L/ys_loop --frame --input $S/$2.txt "${b[@]}" --loop-from $3 --loop-to $4 --loop-out $L/$1.bin --every 11 $L/$1.pics --every-from $3 $R/ys_cue/ys.cue $4 $L/$1.pics/last.ppm > /dev/null 2>&1 && touch $L/$1.pics/done_11
  echo "$1: $(ls $L/$1.pics | grep -c '^q') pictures, $(stat -c %s $L/$1.bin) bytes"
}
export -f one
sed 's/ *#.*//' $P/${YS_WINDOWS:-windows.txt} | grep . | xargs -P ${JOBS:-3} -L 1 bash -c 'one $0 $1 $2 $3'
