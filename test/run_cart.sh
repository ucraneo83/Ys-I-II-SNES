#!/usr/bin/env bash
# run_cart.sh [ROUTE:START:PIECES ...]   the scripted player without MSU-1: do the right pieces of the CD come from the cartridge, and does the store never run dry?
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
T=$YSD; export T; B=${YS_BUILD:-$YS_HOME/build}; M=$YS_HOME/build_nomsu$YS_TAG; export M; mkdir -p $M; cp $B/ys-snes.sfc $B/vars.txt $B/prog.sym $M/
one() { IFS=: read r s w <<< "$1"; n=c$YS_TAG$r; YS_BUILD=$M YS_AID=1 YS_MSU=$T/test/cart.lua LIMIT=${LIMIT:-300} YS_LAST=${YS_LAST:-9500} TAIL=1 nice bash $T/port/run_play.sh $n $r $s > $YS_HOME/test/$n.out 2>&1
  L=$YS_HOME/test/play_$n; g=$(sed -n 's/.*: piece //p' $L/cart.txt | paste -sd,); d=$(grep -c "DRY\|SILENT" $L/cart.txt); y=$(sed -n "s/.*each other again \([0-9]*\).*/\1/p" $L/cart.txt | tail -1); grep -q "route is done" $L/play.txt || e=" (route not finished)"; [ "$g" = "$w" ] && [ $d = 0 ] && [ "$y" = 0 ] && [ -z "$e" ] && echo "cartridge $r: right ($g), $(grep 'least store' $L/cart.txt | tail -1 | cut -d: -f2)" || echo "cartridge $r: WRONG, pieces $g instead of $w, dry or silent $d times, lost each other $y times$e"; }
export -f one; printf '%s\n' ${*:-k3:k2:7,100,7 b1:a3:4,17,4,5 n2:n1:7,30,7 j1:i1:3,96,3,7} | xargs -P ${JOBS:-2} -I{} bash -c 'one {}'
