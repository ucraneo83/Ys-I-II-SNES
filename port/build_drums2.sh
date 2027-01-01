#!/usr/bin/env bash
# build_drums2.sh SRC BUILD STREAM   Ys II with the disc's drums on the sound chip (docs/DRUMS.md): from ~/ys/drums2 (made by tools/drums from the maintainer's own disc), the logs of the chip's own pieces (~/ys/snd2) and the packed streams
#   -> BUILD/sound.img, drums.bin (blocks), drums.inc, sndarea.inc, drmem.inc, stream.bin with the drums taken out of those pieces
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
set -e; D=$1; B=$2; M=$3; S=$YS_HOME; R=$S/drums2; T=$S/tools/pvsneslib/devkitsnes/bin; cd $B
cp $D/src/sound.spc $D/src/drums.spc $D/src/extra.spc $D/src/drvars.inc .; python3 $D/tools/build_drums2.py $D $R none $S/snd2 $B
a() { $T/wla-spc700 $4 -o $1.obj $1.spc; printf '[objects]\n'$1'.obj\n' > slink; $T/wlalink -b slink $2.bin; }
a sound driver x '-D DRUMS=1'; a drums drumcode; a extra extra
: > timing.txt; for n in $YS_PIECES2; do cat $R/$n/timing.txt >> timing.txt; done; python3 $D/tools/build_drums2.py $D $R timing.txt $S/snd2 $B $YS_PIECES2
python3 - $R $M $YS_PIECES2 <<'PY'
import sys
R, M = sys.argv[1:3]; m = bytearray(open(M + '/stream.bin', 'rb').read()); T = {int(l.split()[0]): list(map(int, l.split())) for l in open(M + '/stream.txt')}
for n in map(int, sys.argv[3:]):
    q = open(f'{R}/{n}/stream.bin', 'rb').read(); _, first, loop, total, d = T[n]; k = list(map(int, open(f'{R}/{n}/stream.txt').read().split())); assert k[2] == loop - first and k[3] == total and k[4] == d and len(q) == total * 153, f'piece {n}: another cut {k}, {first} {loop} {total} {d}'; m[first * 153:(first + total) * 153] = q
open('stream.bin', 'wb').write(m)
PY
