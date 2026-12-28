#!/usr/bin/env bash
# run_access.sh JOBS SESSION...   log what every instruction touches; results in ~/ys/access. "all" = every session
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
set -uo pipefail
R="$YS_HOME/reference"; T=$YSD/port; P="$R/PCERecomp"; export O="$YS_HOME/access" S="$R/YsRecomp/games/ys/sessions" R
mkdir -p "$O"; J=$1; shift
if [ ! -x "$O/ys_access" ] || [ $T/ys_access.c -nt "$O/ys_access" ]; then
  gcc -O3 -march=native -flto=auto -w -I"$P/runtime" -I"$P/tools/trace" $T/ys_access.c "$P/tools/trace/pce_trace.c" $(find "$P/runtime" -name '*.c') "$P/tools/trace/input_script.c" "$P/tools/trace/profiler.c" -lm -o "$O/ys_access" || exit 1
fi
one() {
  s=$1; [ -s "$O/$s.acc" ] && [ "$O/$s.acc" -nt "$O/ys_access" ] && exit 0
  n=$(sed -n 's/^# frames: //p' "$S/$s.txt" | tr -d '\r'); b=(); [ -f "$S/$s.brm" ] && b=(--bram "$S/$s.brm")
  t0=$SECONDS
  "$O/ys_access" --frame --input "$S/$s.txt" "${b[@]}" --access-out "$O/$s.acc" "$R/ys_cue/ys.cue" "$n" "$O/$s.ppm" > "$O/$s.log" 2>&1
  echo "$s exit $? frames $n seconds $((SECONDS - t0))"; rm -f "${O:?}/$s.ppm"
}
export -f one
[ "$1" = all ] && set -- $(for f in $S/*.txt; do echo "$(sed -n 's/^# frames: //p' $f | tr -d '\r') $(basename $f .txt)"; done | sort -rn | cut -d' ' -f2)
printf '%s\n' "$@" | xargs -P "$J" -I{} bash -c 'one {}'
