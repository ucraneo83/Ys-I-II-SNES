#!/usr/bin/env bash
# build2.sh [code]   Ys Book II: ~/ys/ii/build/ys-snes.sfc. As build.sh, from the disc's program $30 and its areas
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
set -e; export YS_BOOK=2 YS_PROG=30; D=${YS_SRC:-$YSD}; B=${YS_BUILD:-$YS_HOME/ii/build}; T=$YS_HOME/tools/pvsneslib/devkitsnes/bin; G=$YS_HOME/reference/ys_pce_data.bin; M=${YS_STREAM:-$YS_HOME/stream2}; mkdir -p $B
if [ "$1" != code ]; then python3 $D/tools/conv_ys1.py $G $B; python3 $D/port/conv_logic.py $G $B/data2.bin; fi
python3 $D/port/translate.py $YS_HOME/analysis.pickle $D/port/hooks2.txt $B/logic.asm $B/logic.json 34,36,38,3A,3C,3E,40,42,44,46,48,4A,4C,4E,50
printf '.DEFINE BOOK 2\n.DEFINE SCNUM 48\n.DEFINE SCSTART 1\n.DEFINE ICONTAB $%s\n.DEFINE THING1 $18\n.DEFINE THINGS $40\n' ${ICONTAB:-0EA3} > $B/book.inc
cp $D/src/*.asm $B/; sed -i 's/NAME "YS BOOK I            "/NAME "YS BOOK II           "/; s/^\.ROMBANKS 16/.ROMBANKS 24/' $B/ys.asm
n=$(awk '{t += $4} END {print int((t + 213) / 214)}' $M/stream.txt); python3 $D/tools/film_pack.py $B/film.bin $B/film.inc $n $B/data2.bin.areas $YS_HOME/film/two0.pickle:1546=21,end=8609 $YS_HOME/film/two1.pickle:93062=24 $YS_HOME/film/two2.pickle:570=26 $YS_HOME/film/two3.pickle:310=27 $(bash $D/tools/build_title.sh $D)          # (made by port/film2.sh; when the pieces begin: see build_film.sh)
python3 $D/tools/stream_inc.py $M/stream.txt $B/stream.inc; python3 $D/tools/snd_sets.py $D $YS_HOME/snd2 $B; python3 $D/tools/sky2.py $G $B
cd $B; $T/wla-65816 -o ys.obj ys.asm; printf '[objects]\nys.obj\n' > link; $T/wlalink -S link prog.sfc
python3 $D/tools/mkrom.py prog.sfc data.bin data2.bin sound.img $M/stream.bin film.bin ys-snes.sfc $(sed -n 's/^.DEFINE LOGICSIZE \$//p' logic.asm)
awk '/^\.ENUM/{a=16+7936;on=1;next} /^\.ENDE/{on=0} on&&$2=="dw"{printf "%s %d\n",$1,a; a+=2} on&&$2=="dsb"{printf "%s %d\n",$1,a; a+=$3}' ys.asm > vars.txt
