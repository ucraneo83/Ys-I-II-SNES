#!/usr/bin/env bash
# Build the SNES ROM from the disc data: ~/ys/build/ys-snes.sfc
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
set -e
D=${YS_SRC:-$YSD}; B=${YS_BUILD:-$YS_HOME/build}; T=$YS_HOME/tools/pvsneslib/devkitsnes/bin; mkdir -p $B
if [ "$1" != code ]; then python3 $D/tools/conv_ys1.py $YS_HOME/reference/ys_pce_data.bin $B & m=$!; python3 $D/port/conv_logic.py $YS_HOME/reference/ys_pce_data.bin $B/data2.bin; wait $m || { echo "the maps could not be built"; exit 1; }; fi
AREAS=$(bash $D/port/areas.sh)
python3 $D/port/translate.py $YS_HOME/analysis.pickle $D/port/hooks.txt $B/logic.asm $B/logic.json $AREAS
printf '.DEFINE BOOK 1\n.DEFINE SCNUM 57\n.DEFINE SCSTART 57\n.DEFINE ICONTAB $0E7E\n.DEFINE THING1 $14\n.DEFINE THINGS $32\n' > $B/book.inc; cp $D/src/ys.asm $D/src/native.asm $D/src/load.asm $D/src/window.asm $D/src/panel.asm $D/src/menu.asm $D/src/map.asm $D/src/sound.asm $D/src/stream.asm $D/src/options.asm $D/src/film.asm $D/src/unseen.asm $B/; bash $D/tools/build_film.sh $D $B; [ -s $YS_HOME/stream/stream.bin ] || { [ $(ls $YS_HOME/msu/*.pcm 2>/dev/null | wc -l) -ge 44 ] || python3 $D/tools/build_msu.py "$YS_HOME/reference/disc.chd" $YS_HOME/reference/ys_pce_data.bin $YS_HOME/msu; python3 $D/tools/build_stream.py $YS_HOME/msu $YS_HOME/stream; }; python3 $D/tools/stream_inc.py $YS_HOME/stream/stream.txt $B/stream.inc; bash $D/port/build_snd.sh $D $B; cd $B; $T/wla-65816 -o ys.obj ys.asm; printf '[objects]\nys.obj\n' > link; $T/wlalink -S link prog.sfc
python3 $D/tools/mkrom.py prog.sfc data.bin data2.bin sound.img $YS_HOME/stream/stream.bin film.bin ys-snes.sfc $(sed -n 's/^.DEFINE LOGICSIZE \$//p' logic.asm)
# addresses of the variables, for the tests: ours lie from $1F10 on
awk '/^\.ENUM/{a=16+7936;on=1;next} /^\.ENDE/{on=0} on&&$2=="dw"{printf "%s %d\n",$1,a; a+=2; if (a > 8192) {print "direct page full" > "/dev/stderr"; exit 1}} on&&$2=="dsb"{printf "%s %d\n",$1,a; a+=$3; if (a > 8192) {print "direct page full" > "/dev/stderr"; exit 1}}' ys.asm > vars.txt
