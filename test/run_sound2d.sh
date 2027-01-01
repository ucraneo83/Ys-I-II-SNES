#!/usr/bin/env bash
# run_sound2d.sh BUILD   Ys II with drums (tools/build_drums2.py): every effect of every area's set and every piece of the chip's own against the original's sound chip, at the title menu, after the set has come in place of the first one
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
T=$YSD/test; export YS_ASK=400 YS_SNDDIR=$YS_HOME/snd2 YS_PART=; B=$1; O=$YS_HOME/test/sound2d; mkdir -p $O; S=$YS_SNDDIR/sets_drums
mapfile -t L < <(python3 - $YS_SNDDIR $B <<'PY'
import re, sys
D, B = sys.argv[1:]; A = [int(x) for x in re.search(r'SNDAREA:\s+\.db (.*)', open(B + '/sndarea.inc').read())[1].split(',')]; seen = set(); own = set()
for f, b in zip(range(0x34, 0x51, 2), A):
    s = open(f'{D}/areas/{f:02X}.tab').read().split('\n')[1].split(); fx = [x for x in s if int(x, 16) >= 0x12]
    if b not in seen: seen.add(b); print(f'{f:02X};{b};{" ".join(fx)};{"_".join(fx)[:200]}.bin;')
    for x in s:
        if int(x, 16) < 0x12 and x not in own: own.add(x); print(f'{f:02X}/{x};{b};{x};{"_".join(fx)[:200]}.bin;own_{x}.bin')
PY
)
one() { IFS=';' read n b only bin own <<< "$1"; n=${n/\//_}; export YS_SNDONLY="$only" YS_SET=$b YS_SNDBIN="$S/$bin" YS_OUT=$O/$n YS_VARS=$B/vars.txt YS_OWN=${own:+$S/$own}; H=$O/home$n; mkdir -p $O/$n $H/Saves; rm -f $O/$n/regs.txt
  YS_LIST="$(python3 $T/sound_check.py list)" bash $T/../port/slot.sh timeout ${LIMIT:-300} nice ${YS_EMU:-$HOME/emu/harness}/mesenh-exlo $H $B/ys-snes.sfc $T/sound.lua ${LIMIT:-295} > $O/$n/log.txt 2>&1 || tail -2 $O/$n/log.txt; echo "$n (set from block $b): $(python3 $T/sound_check.py check $O/$n/regs.txt 2>&1 | tail -4 | tr '\n' ';' | cut -c1-330)"; }
for l in "${L[@]}"; do [[ -z $ONLY || $l == $ONLY ]] && one "$l"; done
