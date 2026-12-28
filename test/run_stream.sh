#!/usr/bin/env bash
# run_stream.sh [1|2|3 ...]   the CD's music from the cartridge: 1, 2 every piece, 3 loop, end, pause, fades, effects over the music, quick changes. JOBS emulators at a time (without the MSU-1 files beside the ROM)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
export P=$(cd $(dirname $0)/..; pwd) B=${YS_BUILD:-$YS_HOME/build} H=${YS_EMU:-$HOME/emu/harness}/mesenh-exlo; X=$YS_HOME/build_nomsu$YS_TAG; export X; mkdir -p $X; cp $B/ys-snes.sfc $X/
one() { O=$YS_HOME/test/stream_$1$YS_TAG; mkdir -p $O/home/Saves; rm -f "${O:?}"/*.bin "${O:?}"/*.txt; L=${LIMIT:-280}; export YS_OUT=$O YS_N=450
  case $1 in 1) export YS_LIST="$A";; 2) export YS_LIST="$Z";; esac
  if [ $1 = 3 ]; then timeout $L nice $H $O/home $X/ys-snes.sfc $P/test/stream2.lua $((L - 5)) > $O/log.out 2>&1; python3 $P/test/stream2_check.py $O; else timeout $L nice $H $O/home $X/ys-snes.sfc $P/test/stream.lua $((L - 5)) > $O/log.out 2>&1; python3 $P/test/stream_check.py $O; fi; }
# without the recorded loops (the music comes as notes): the sound of the cutscenes and the speech; 3 needs loops
if ! grep -q '^3 ' $YS_HOME/stream/stream.txt; then A='21 22 28 23' Z='29 30 31 96 100 104' D='1 2'; else A='3 4 5 6 7 17 18' Z='19 29 30 31 96 100 104' D='1 2 3'; fi; export A Z
export -f one; printf '%s\n' ${*:-$D} | xargs -P ${JOBS:-2} -I{} bash -c 'one {}'
