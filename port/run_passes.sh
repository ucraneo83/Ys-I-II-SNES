#!/usr/bin/env bash
# run_passes.sh SCENE [ROM]   how many lines of the screen a pass of the main loop takes (262 = one frame); with a ROM: that one, too, at the same time
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
P=$YSD/port
one() { O=$YS_HOME/test/passes_$1; mkdir -p $O $YS_HOME/test/home_passes_$1; rm -f $O/passes.txt
  YS_SCENES="$3" YS_SYM=$( [ $1 = now ] && echo $YS_HOME/build/prog.sym ) YS_OUT=$O YS_VARS=$YS_HOME/build/vars.txt timeout 60 ${YS_EMU:-$HOME/emu/harness}/${MESEN:-mesenh-exlo} $YS_HOME/test/home_passes_$1 "$2" $P/passes.lua 55 > $O/log.txt 2>&1 || tail -3 $O/log.txt
  sed "s/^/$1 scene $3 /" $O/passes.txt; }
one now $YS_HOME/build/ys-snes.sfc "$1" > /tmp/passes.$$ & [ -n "$2" ] && one released "$2" "$1"; wait; cat /tmp/passes.$$; rm -f /tmp/passes.$$
