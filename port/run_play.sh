#!/usr/bin/env bash
# run_play.sh NAME ROUTE [START]   play a route (play.lua). START: "new" = a new game, "keep" = CONTINUE from this run's battery memory, NAME2 = from that run's
#   YS_BUILD: another build
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
P=$YSD/port; T=$YS_HOME/test; B=${YS_BUILD:-$YS_HOME/build}; O=$T/play_$1; H=$T/home_play_$1; mkdir -p $O $H/Saves; rm -f "${O:?}"/*; E=$YS_HOME/build/exits.txt; [ "$YS_BOOK" = 2 ] && E=$YS_HOME/ii/build/exits.txt; [ -s $E ] || python3 $P/exits_list.py > $E
[ "${3:-new}" = new ] || export YS_CONT=1
case "${3:-new}" in new) rm -f $H/Saves/ys-snes.srm;; keep) ;; *) cp $T/home_play_$3/Saves/ys-snes.srm $H/Saves/;; esac
YS_SYM=$B/prog.sym YS_ROUTE=$P/routes/$2.txt YS_EXITS=$E YS_OUT=$O YS_VARS=$B/vars.txt bash $YSD/port/slot.sh timeout ${LIMIT:-110} ${YS_EMU:-$HOME/emu/harness}/${MESEN:-mesenh-exlo} $H $B/ys-snes.sfc $P/play.lua ${LIMIT:-105} > $O/log.txt 2>&1 || { echo "exit $?"; tail -3 $O/log.txt; }
cut -c1-170 $O/play.txt | tail -${TAIL:-45}
