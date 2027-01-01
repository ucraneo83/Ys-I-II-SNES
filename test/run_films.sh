#!/usr/bin/env bash
# run_films.sh BOOK BUILD OLD [FILM ...]   the films of a game (Ys I: 0 opening, 1 beginning, 2 ending; Ys II: 0 opening, 1 beginning, 2 ending, 3 names) on two builds, ~/ys/BUILD against ~/ys/OLD (one whose films are right): the same
# music and speech at the same picture. (The scripted playthroughs leave the films out, and the picture test runs without an ear: the drums' counters lay in the films' memory, and nobody noticed that the opening had lost its sound)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
D=$YSD; K=$1; N=$2; O=$3; shift 3; [ $# -gt 0 ] || { [ $K = 1 ] && set -- 0 1 2 || set -- 0 1 2 3; }; ulimit -v $((1536 * 1024)); R=0
for s in "$@"; do for b in $N $O; do T=$YS_HOME/test/films_$K${b//\//_}_$s; [ $b = $O ] && [ "$(tail -c 60 $T/films.txt 2>/dev/null | grep -c "over\|stopped")" = 1 ] && [ $T/films.txt -nt $YS_HOME/$b/ys-snes.sfc ] && continue
    mkdir -p $T/home; rm -f "${T:?}"/*.png "${T:?}"/*.txt; YS_OUT=$T YS_STAGE=$s timeout ${LIMIT:-560} nice -n 15 ${YS_EMU:-$HOME/emu/harness}/mesenh-exlo $T/home $YS_HOME/$b/ys-snes.sfc $D/test/films.lua $((${LIMIT:-560} - 5)) > $T/log.out 2>&1; done
  python3 $D/test/films_check.py $YS_HOME/test/films_$K${N//\//_}_$s $YS_HOME/test/films_$K${O//\//_}_$s "book $K, film $s" || R=1; done; exit $R
