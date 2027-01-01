#!/usr/bin/env bash
# build_drums.sh SRC BUILD   Ys I with the disc's drums on the sound chip (docs/DRUMS.md): from ~/ys/drums (made by tools/drums from the maintainer's own disc) and the logs of the chip's own pieces
#   -> BUILD/sound.img (program, resident data), drums.bin (blocks), drums.inc, drmem.inc, stream.bin with the drums taken out of those pieces
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
set -e; D=$1; B=$2; S=$YS_HOME; R=$S/drums; T=$S/tools/pvsneslib/devkitsnes/bin; PIECES=${YS_PIECES:-3}; cd $B
if [ ! -s $R/slot.bin ] || [ $D/port/snd_conv.py -nt $R/slot.bin ]; then YS_SLOT=$R/slot.bin python3 $D/port/snd_conv.py $S/snd $R/sound.bin | tail -2; fi
cp $D/src/sound.spc $D/src/drums.spc $D/src/extra.spc $D/src/drvars.inc .; python3 $D/tools/build_drums.py $R none $R/slot.bin none drmem.inc none
$T/wla-spc700 -D DRUMS=1 -o sound.obj sound.spc; printf '[objects]\nsound.obj\n' > slink; $T/wlalink -b slink driver.bin; $T/wla-spc700 -o drums.obj drums.spc; printf '[objects]\ndrums.obj\n' > slink; $T/wlalink -b slink drumcode.bin; $T/wla-spc700 -o extra.obj extra.spc; printf '[objects]\nextra.obj\n' > slink; $T/wlalink -b slink extra.bin
: > timing.txt; for n in $PIECES; do cat $R/$n/timing.txt >> timing.txt; done; python3 $D/tools/build_drums.py $R timing.txt $R/slot.bin drums.bin drums.inc drumcode.bin $PIECES
python3 - $R $S/stream $PIECES <<'PY'
import struct, sys
R, S = sys.argv[1:3]; d, s = open('driver.bin', 'rb').read(), bytearray(open(R + '/sound.bin', 'rb').read()); x = open('extra.bin', 'rb').read(); assert len(x) <= 0x100 and not any(s[0x100:0x200]); s[0x100:0x100 + len(x)] = x; assert len(d) <= 0x800, f'{len(d)} bytes of program'
s += bytes(-len(s) % 3); open('sound.img', 'wb').write(struct.pack('<2H', len(d), 0x200) + d + struct.pack('<2H', 0, 0x200) + struct.pack('<HB', len(s) // 3, 0) + s); print('sound:', len(d), 'bytes of program,', len(s), 'of data')
m = bytearray(open(S + '/stream.bin', 'rb').read()); T = {int(l.split()[0]): list(map(int, l.split())) for l in open(S + '/stream.txt')}
for n in map(int, sys.argv[3:]):
    q = open(f'{R}/{n}/stream.bin', 'rb').read(); _, first, loop, total, _ = T[n]; w = open(f'{R}/{n}/timing.txt').read().split(); assert len(q) == total * 153 and loop - first == int(w[3]), f'piece {n}: another cut'; m[first * 153:(first + total) * 153] = q
open('stream.bin', 'wb').write(m)
PY
