#!/usr/bin/env bash
# ii_sessions.sh   which recorded sessions of the original are in Ys II, and in which scenes, from which frame on -> ~/ys/ii/sessions.txt
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
R=$YS_HOME/reference; S=$R/YsRecomp/games/ys/sessions; O=$YS_HOME/loop; F=$YS_HOME/ii/sessions.txt; : > $F
for t in $(ls -S -r $S/session_*.txt); do n=$(basename $t .txt); l=$(grep -E '^[0-9]' $t | tail -1 | cut -d' ' -f1); b=(); [ -f $S/$n.brm ] && b=(--bram $S/$n.brm)
  timeout 400 $O/ys_loop --frame --input $t "${b[@]}" --loop-from 0 --loop-to ${l:-5000} $R/ys_cue/ys.cue ${l:-5000} $O/x.ppm 2>/dev/null | awk '/^frame/ {k = strtonum("0x" $6); if (k >= 52 && k < 96) print}' > /tmp/ii.txt; c=$(wc -l < /tmp/ii.txt); [ $c -gt 0 ] && { echo "== $n (to $l)" >> $F; cat /tmp/ii.txt >> $F; echo "$n: $c changes of scene in Ys II, frames $(head -1 /tmp/ii.txt | cut -d' ' -f2) to $l, scenes $(awk '{print $4}' /tmp/ii.txt | uniq | head -40 | tr '\n' ' ')"; }; done; rm -f /tmp/ii.txt; echo done
