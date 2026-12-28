#!/usr/bin/env bash
# scan_story.sh SESSION ...   the way a player went: scenes, story flags, things, level -> ~/ys/loop/SESSION.story     (JOBS at a time, 2 if not given)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
R=$YS_HOME/reference; P=$R/PCERecomp; export O=$YS_HOME/loop S=$R/YsRecomp/games/ys/sessions R; T=$YSD/port
gcc -O3 -march=native -flto=auto -w -I"$P/runtime" -I"$P/tools/trace" -include stdlib.h -include string.h $T/ys_loop.c "$P/tools/trace/pce_trace.c" $(find "$P/runtime" -name '*.c') "$P/tools/trace/input_script.c" "$P/tools/trace/profiler.c" -lm -o "$O/ys_story" || exit 1
one() { b=(); [ -f "$S/$1.brm" ] && b=(--bram "$S/$1.brm"); n=$(sed -n 's/^# frames: //p' "$S/$1.txt" | tr -d '\r'); YS_STORY=1 nice "$O/ys_story" --frame --input "$S/$1.txt" "${b[@]}" "$R/ys_cue/ys.cue" $n "$O/$1.story.ppm" 2>/dev/null | grep '^frame' > "$O/$1.story"; rm -f "$O/$1.story.ppm"; echo "$1: $(wc -l < $O/$1.story) lines, $n frames"; }
export -f one; printf '%s\n' "$@" | xargs -P ${JOBS:-2} -I{} bash -c 'one {}'
