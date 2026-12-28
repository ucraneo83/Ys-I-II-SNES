#!/usr/bin/env bash
# run_sound2.sh [SET ...]   Ys II: every sound of a set against the original's sound chip, at the title menu, after the set has come in place of the first one (sets: tools/snd_sets.py)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
T=$YSD/test; export YS_SNDDIR=$YS_HOME/snd2; B=${YS_BUILD:-$YS_HOME/ii/build}; O=$YS_HOME/test/sound2; mkdir -p $O; S=$YS_SNDDIR/sets
mapfile -t L < <(python3 - $YS_SNDDIR <<'PY'
import sys; print('\n'.join(dict.fromkeys(' '.join(open(f'{sys.argv[1]}/areas/{f:02X}.tab').read().split('\n')[1].split()) + (' BELL' if f == 0x46 else '') for f in range(0x34, 0x51, 2))))
PY
)
bad=0; for i in ${*:-$(seq 0 $((${#L[@]} - 1)))}; do n=${L[$i]// /_}; export YS_SNDONLY="${L[$i]% BELL}" YS_SET=$i YS_PART=; export YS_SNDBIN="$S/${n:0:200}.bin" YS_OUT=$O/$i YS_VARS=$B/vars.txt; H=$O/home$i; mkdir -p $O/$i $H/Saves; cp $YS_HOME/test/home_play_ii_s0/Saves/ys-snes.srm $H/Saves/; rm -f $O/$i/regs.txt
  YS_LIST="$(python3 $T/sound_check.py list)" bash $T/../port/slot.sh timeout ${LIMIT:-300} nice ${YS_EMU:-$HOME/emu/harness}/mesenh-exlo $H $B/ys-snes.sfc $T/sound.lua ${LIMIT:-295} > $O/$i/log.txt 2>&1 || tail -2 $O/$i/log.txt
  echo "set $i: $(python3 $T/sound_check.py check $O/$i/regs.txt | tr '\n' ';' | cut -c1-420)"; done
