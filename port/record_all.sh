#!/usr/bin/env bash
# record_all.sh [NAME ...]   every cutscene of the original again (~/ys/film/*.bin; the old ones go to ~/ys/film/old)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
P=$YSD/port; F=$YS_HOME/film; R=$YS_HOME/reference; S=$R/YsRecomp/games/ys/sessions; mkdir -p $F/old; cd $P; export TAIL=1
rec() { [ -s $F/$1.bin ] && mv $F/$1.bin $F/old/; bash run_film.sh "$@" || exit 1; [ -s $F/$1.bin ] || { echo "$1 was not recorded"; exit 1; }; echo "$(date +%T) $1: $(wc -c < $F/$1.bin) bytes"; }
for n in ${*:-intro title start begin two2 two3 end two1}; do case $n in
intro) rec intro 200 8500;; two2) YS_LOADS=2C rec two2 200 13000;; two3) YS_LOADS=55 rec two3 200 26000;; start) rec start 2000 5400 session_20261017_181314;; end) rec end 81400 92640 session_20261023_000904;; two1) rec two1 92600 97000 session_20261023_000904;;
title) s=$S/session_20261017_181314; { grep "^#" $s.txt; grep -v "^#" $s.txt | awk '$1 <= 1743'; } > $S/session_mine_title.txt; cp $s.brm $S/session_mine_title.brm; rec title 2000 5000 session_mine_title; rm $S/session_mine_title.*;;
begin) cp $P/sessions/new_game.txt $S/session_mine_new.txt; rec begin 1600 10800 session_mine_new; rm $S/session_mine_new.txt;; esac; done
