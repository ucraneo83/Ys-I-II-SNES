#!/usr/bin/env bash
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
T=$YSD/test; O=$YS_HOME/test/panel${1:-1}; B=${YS_BUILD:-$YS_HOME/build}; mkdir -p $O $YS_HOME/test/homep${1:-1}
python3 $T/panel_check.py plan $O ${1:-1}
YS_OUT=$O YS_VARS=$B/vars.txt bash $YSD/port/slot.sh timeout ${LIMIT:-240} ${YS_EMU:-$HOME/emu/harness}/${MESEN:-mesenh-exlo} $YS_HOME/test/homep${1:-1} $B/ys-snes.sfc $T/panel.lua $((${LIMIT:-240} - 5)) > /dev/null 2>&1; python3 $T/panel_check.py check $O
