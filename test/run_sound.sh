#!/usr/bin/env bash
# run_sound.sh [music1|music2|effects ...]   every sound of Ys I, picture by picture against the original's sound chip (needs the logs: port/run_snd_all.sh); two emulators at a time
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
T=$YSD/test; export T B=${YS_BUILD:-$YS_HOME/build}
one() { export YS_PART=$1; O=$YS_HOME/test/sound_$1$YS_TAG; H=$YS_HOME/test/home_sound_$1$YS_TAG; mkdir -p $O $H/Saves; cp $YS_HOME/test/home_play_a2/Saves/ys-snes.srm $H/Saves/
  YS_LIST="$(python3 $T/sound_check.py list)" YS_OUT=$O YS_VARS=$B/vars.txt bash $YSD/port/slot.sh timeout ${LIMIT:-300} nice ${YS_EMU:-$HOME/emu/harness}/${MESEN:-mesenh-exlo} $H $B/ys-snes.sfc $T/sound.lua ${LIMIT:-295} > $O/log.txt 2>&1 || tail -3 $O/log.txt
  echo "$1: $(python3 $T/sound_check.py check $O/regs.txt)"; }
export -f one; printf '%s\n' ${*:-effects music1 music2} | xargs -P ${JOBS:-2} -I{} bash -c 'one {}'
