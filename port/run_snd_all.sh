#!/usr/bin/env bash
# run_snd_all.sh   every sound of Ys I once, from the first area that has it -> ~/ys/snd/AREA_NN.txt
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
P=$YSD/port; D=${YS_SNDDIR:-$YS_HOME/snd}; mkdir -p $D/areas; rm -f $D/*.txt; python3 $P/snd_areas.py $D/areas > $D/areas/list; have=' '; cd $P
for a in ${YS_SNDAREAS:-0C 0E 10 12 14 16 18 1A 1C 1E 59}; do
  new=''; for n in $(tail -1 $D/areas/$a.tab); do case "$have" in *" $n "*) ;; *) new="$new $n"; have="$have$n ";; esac; done
  [ -n "$new" ] && YS_ONLY="$new" YS_AREA=$a JOBS=${JOBS:-2} bash run_snd.sh 0 5F ${YS_SNDMAX:-9000} > /dev/null 2>&1; done
echo "$(ls $D/*.txt | wc -l) sounds"
