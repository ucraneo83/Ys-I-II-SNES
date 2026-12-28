#!/usr/bin/env bash
# build_title.sh SRC   the title of both games (one on the disc): two recordings of it, joined, converted -> prints the name of the result for film_pack.py. Needs ~/ys/film/title.bin and start.bin
# (port/run_film.sh: START skips the opening in both; in title.bin nobody presses a button after that, in start.bin somebody presses RUN) and title_line.png (our line of the menu, 200 x 8 dots)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
D=$1; F=$YS_HOME/film; set -e
if ! [ $F/name.pickle -nt $D/tools/conv_film.py -a $F/name.pickle -nt $D/tools/title_merge.py ]; then python3 $D/tools/title_merge.py $F/title.bin $F/start.bin $F/name.bin >&2; YS_BOOK=1 YS_TITLE=$F/title_line.png nice python3 $D/tools/conv_film.py $F/name.bin $F/name 1 9999 >&2; fi
echo $F/name.pickle:
