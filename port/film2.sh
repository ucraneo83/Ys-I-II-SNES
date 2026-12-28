#!/usr/bin/env bash
# film2.sh [NAME ...]   Ys II's cutscenes: record them from the original if needed, convert them for the SNES -> ~/ys/film/two*.pickle
# two1: Lilia, before the game (program $24; at the end of a session that finishes Ys I); two2: the ending ($2C), two3: the names of its makers ($55): both loaded straight away (YS_LOADS)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
F=$YS_HOME/film; D=$YSD; export YS_BOOK=2; cd $D
[ -s $F/two1.bin ] || bash port/run_film.sh two1 92600 105900 session_20261023_000904; [ -s $F/two2.bin ] || YS_LOADS=2C bash port/run_film.sh two2 200 13000; [ -s $F/two3.bin ] || YS_LOADS=55 bash port/run_film.sh two3 200 26000
[ -e $F/two0.bin ] || { mkdir -p $F/b2; ln -sf $F/intro.bin $F/b2/intro.bin; }          # the opening of both games, naming Book II (film_look.py)
for q in "two0 201 8420" "two1 92622 96911" "two2 201 10392" "two3 201 20000"; do set -- $q "$@"; n=$1 a=$2 z=$3; shift 3; [ $# -gt 0 ] && ! echo " $* " | grep -q " $n " && continue
  [ -s $F/$n.pickle ] && [ "$(cat $F/$n.range 2>/dev/null)" = "$a $z" ] && [ $F/$n.pickle -nt tools/conv_film.py ] && { echo "$n is there"; continue; }
  echo "== $n"; python3 tools/conv_film.py $([ $n = two0 ] && echo $F/b2/intro.bin || echo $F/$n.bin) $F/$n $a $z 300 2>&1 | tail -${TAIL:-9} | cut -c1-300; [ ${PIPESTATUS[0]} = 0 ] && echo "$a $z" > $F/$n.range; done; ls -la $F/two*.pickle | cut -c20-
