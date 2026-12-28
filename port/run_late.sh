#!/usr/bin/env bash
# run_late.sh ["SCENES"] [ROM]   frames without a new picture while somebody walks about, scene by scene, each with its own dice (name a scene more than once:
# the enemies make a big difference). With a ROM: that one, too, at the same time (its variables must lie where ours do)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
P=$YSD/port
one() { O=$YS_HOME/test/late_$1; mkdir -p $O $YS_HOME/test/home_late_$1; rm -f $O/late.txt
  YS_SCENES="$3" YS_OUT=$O YS_VARS=$YS_HOME/build/vars.txt timeout 85 ${YS_EMU:-$HOME/emu/harness}/${MESEN:-mesenh-exlo} $YS_HOME/test/home_late_$1 "$2" $P/late.lua 80 > $O/log.txt 2>&1 || tail -3 $O/log.txt
  awk -v n=$1 '/^scene/{s = $2; sub(":", "", s); a[s] = a[s] " " $3; t[s] += $3; c[s]++; if (/left/) a[s] = a[s] "(left)"} /light/{print n ": " $0} END{for (s in a) printf "%s: scene %s:%s  average %.0f of 600 late\n", n, s, a[s], t[s] / c[s]}' $O/late.txt | sort; }
S="${1:-6 7 8 1 0}"; t=$SECONDS
R=$YS_HOME/build/ys-snes.sfc
if [ -n "$2" ]; then one now $R "$S" > /tmp/late_now.$$ & one released "$2" "$S"; wait
else w=($S); h=$(( (${#w[@]} + 1) / 2 )); one now2 $R "${w[*]:h}" > /tmp/late_now.$$ & one now $R "${w[*]:0:h}"; wait; fi      # one ROM: half of the scenes in each of two emulators
cat /tmp/late_now.$$; rm -f /tmp/late_now.$$; echo "$((SECONDS - t)) s"
