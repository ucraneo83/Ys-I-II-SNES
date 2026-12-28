#!/usr/bin/env bash
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
P=$YSD/port; S=$YS_HOME; O=$S/test/after; mkdir -p $O; for q in "1 $S/build 2" "2 $S/ii/build 3"; do set -- $q; mkdir -p $O/h$1; YS_FILM=$3 YS_OUT=$O/b$1.txt timeout 120 ${YS_EMU:-$HOME/emu/harness}/mesenh-exlo $O/h$1 $2/ys-snes.sfc $P/../test/after.lua 110 > /dev/null 2>&1; echo "book $1: $(cat $O/b$1.txt)"; done
