#!/usr/bin/env bash
# run_calm.sh   the option NPC STEPS: the game itself unchanged, half the steps, the setting survives switching off
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
T=$YSD/test; B=${YS_BUILD:-$YS_HOME/build}; O=$YS_HOME/test/calm; H=${YS_EMU:-$HOME/emu/harness}/${MESEN:-mesenh-exlo}; export YS_OUT=$O YS_VARS=$B/vars.txt YS_SYM=$B/prog.sym; mkdir -p $O; rm -f "${O:?}"/*.txt "${O:?}"/*.bin "${O:?}"/*.png
go() { mkdir -p $O/home$1/Saves; [ $1 = m ] || rm -f $O/home$1/Saves/*; timeout 200 nice $H $O/home$1 $B/ys-snes.sfc $T/calm.lua 195 > $O/log$1 2>&1 || tail -2 $O/log$1; }
YS_MODE=0 go 0 & [ "${JOBS:-2}" = 1 ] && wait; YS_MODE=1 go 1 & wait
mkdir -p $O/homem/Saves; cp $YS_HOME/test/home_play_a2/Saves/ys-snes.srm $O/homem/Saves/; YS_MODE=menu YS_FIRST=1 go m; YS_MODE=menu YS_FIRST=0 go m; python3 $T/calm_check.py $O
