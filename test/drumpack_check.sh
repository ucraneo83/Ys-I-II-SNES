#!/usr/bin/env bash
# drumpack_check.sh [BUILD]   the drum packs (tools/drumpack.py): unpacked to an empty place they are byte for byte the material they were made from, damaged ones and ones for which other drums are there change nothing, and Ys I's drums built
# from the unpacked files alone are those of BUILD (a finished build with drums)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
D=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd); S=${YS_HOME:-$YS_HOME}; B=${1:-$S/build}; W=$(mktemp -d); trap 'rm -rf "${W:?}"' EXIT; bad=0; P="python3 $D/tools/drumpack.py"; no() { echo "WRONG: $*"; bad=1; }
for b in 1 2; do f=drums; [ $b = 2 ] && f=drums2; YS_HOME=$S $P pack $b $W/$b.drums || no "pack $b"; YS_HOME=$S $P pack $b $W/again > /dev/null; cmp $W/$b.drums $W/again || no "two packs of $b differ"
  YS_HOME=$W/h $P unpack $W/$b.drums || no "unpack $b"; n=0; for q in $(cd $W/h/$f && find . -type f); do n=$((n + 1)); cmp $W/h/$f/$q $S/$f/$q || no "$q"; done; echo "book $b: $n files the same"; [ $n = $([ $b = 1 ] && echo 30 || echo 77) ] || no "$n files"
  YS_HOME=$W/h $P unpack $W/$b.drums > /dev/null || no "a second time"; done
python3 - $W <<'P'
import sys; w = sys.argv[1]; d = bytearray(open(w + '/1.drums', 'rb').read()); open(w + '/short', 'wb').write(d[:len(d) // 2]); d[len(d) // 2] ^= 255; open(w + '/hurt', 'wb').write(d)
P
for f in short hurt; do YS_HOME=$W/e $P unpack $W/$f 2> /dev/null && no "$f was taken"; [ -e $W/e ] && no "$f left files"; done
echo x >> $W/h/drums/3/d.txt; rm $W/h/drums/4/d.txt; YS_HOME=$W/h $P unpack $W/1.drums 2> /dev/null && no "other drums replaced"; [ -e $W/h/drums/4/d.txt ] && no "wrote beside other drums"
rm -r "${W:?}/h/drums"; YS_HOME=$W/h $P unpack $W/1.drums > /dev/null; cd $W; : > t; for n in 3 4 5 7 17 19; do cat h/drums/$n/timing.txt >> t; done
python3 $D/tools/build_drums.py h/drums t $S/drums/slot.bin d.bin d.inc $B/drumcode.bin 3 4 5 7 17 19 > /dev/null && cmp d.bin $B/drums.bin && echo "Ys I's drums from the pack alone: as in $B" || no "Ys I's drums"
[ $bad = 0 ] && echo "drum packs: right" || { echo "drum packs: WRONG"; exit 1; }
