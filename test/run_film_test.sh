#!/usr/bin/env bash
# run_film_test.sh NAME FIRST STAGE [EVERY [A B]]   a cutscene on the SNES against the original (FIRST: the picture of the recording with which ours begins, as in NAME.range)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
T=$YSD/test; B=${YS_BUILD:-$YS_HOME/build}; O=$YS_HOME/test/film_$1; F=$YS_HOME/film; read a _ < $F/$1.range; [ "$a" = "$2" ] || { echo "WRONG: $1 begins with picture $a, not $2"; exit 1; }; R=$F/$1.bin; [ $1 = two0 ] && R=$F/b2/intro.bin          # (two0: the opening, naming Book II)
mkdir -p $O/home; rm -f "${O:?}"/*.png "${O:?}"/*.txt; mkdir -p $YS_HOME/build_nomsu; cp $B/ys-snes.sfc $YS_HOME/build_nomsu/
YS_OUT=$O YS_SYM=$B/prog.sym YS_STAGE=$3 YS_EVERY=${4:-60} YS_A=${5:-0} YS_B=${6:-9000} timeout ${LIMIT:-280} nice ${YS_EMU:-$HOME/emu/harness}/${MESEN:-mesenh-exlo} $O/home $YS_HOME/build_nomsu/ys-snes.sfc $T/film.lua $((${LIMIT:-280} - 5)) > $O/log.out 2>&1 || tail -2 $O/log.out
python3 $T/film_check.py $O $R $2; grep -c "too long\|ends in line" $O/film.txt; head -3 $O/film.txt
