#!/usr/bin/env bash
# build_snd.sh SRC BUILD   the sound chip's program (src/sound.spc) and its data (snd_conv.py from the logs) -> BUILD/sound.img: size, address and bytes of the program, 0 and its start, then the data in threes
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
D=$1; B=$2; T=$YS_HOME/tools/pvsneslib/devkitsnes/bin; L=${YS_SNDDIR:-$YS_HOME/snd}; export L; set -e
[ "$(ls $L/*_*.txt 2>/dev/null | wc -l)" -ge 41 ] || bash $D/port/run_snd_all.sh
if [ ! -s $L/sound.bin ] || [ $D/port/snd_conv.py -nt $L/sound.bin ] || [ -n "$(find $L -name '*_*.txt' -newer $L/sound.bin | head -1)" ]; then python3 $D/port/snd_conv.py $L $L/sound.bin; fi
cp $D/src/sound.spc $B/; cd $B; $T/wla-spc700 -o sound.obj sound.spc; printf '[objects]\nsound.obj\n' > slink; $T/wlalink -b slink driver.bin
python3 - <<'PY'
import os, struct
d, s = open('driver.bin', 'rb').read(), open(os.environ["L"] + "/sound.bin", "rb").read(); assert len(d) <= 0x800
s += bytes(-len(s) % 3); open('sound.img', 'wb').write(struct.pack('<2H', len(d), 0x200) + d + struct.pack('<2H', 0, 0x200) + struct.pack('<HB', len(s) // 3, 0) + s); print('sound:', len(d), 'bytes of program,', len(s), 'of data')
PY
