#!/usr/bin/env bash
# run_snes9x.sh   every piece of the CD in the Snes9x of RetroArch, the recording against the CD, wave by wave; two at a time
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
D=$YSD/test; T=$YS_HOME/test/snes9x; export D T OMP_NUM_THREADS=1; mkdir -p $T; cp ${YS_BUILD:-$YS_HOME/build}/ys-snes.sfc $T/          # (no MSU-1 files beside it)
one() { o=$T/$1; shift; mkdir -p $o; rm -f "${o:?}"/*.wav; nice python3 $D/snes9x_run.py $T/ys-snes.sfc $o $* > $o.txt 2>&1; grep -h "half\|refuses\|Error" $o.txt; python3 $D/wave_check.py $o $*; }
if grep -q '^3 ' $YS_HOME/stream/stream.txt; then A='a 3 4 5 6 7 17 18' Z='b 19 29 30 31 96 100 104'; else A='a 21 22 28 23' Z='b 29 30 31 96 100 104'; fi
export -f one; printf '%s\n' "$A" "$Z" | xargs -P ${JOBS:-2} -L 1 bash -c 'one $0 $@'
