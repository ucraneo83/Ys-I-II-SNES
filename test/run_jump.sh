#!/usr/bin/env bash
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
O=$YS_HOME/test; mkdir -p $O/homej
YS_OUT=$O/jump.txt YS_VARS=$YS_HOME/build/vars.txt timeout 50 ${YS_EMU:-$HOME/emu/harness}/${MESEN:-mesenh-exlo} $O/homej $YS_HOME/build/ys-snes.sfc $YSD/test/jump.lua 45 > /dev/null 2>&1
echo "scenes seen: $(cat $O/jump.txt) (expected 1 2 3 2 1 0 56)"
