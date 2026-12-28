#!/usr/bin/env bash
# run_disc.sh [ROUTE:START:TRACKS ...]   do the right tracks of the disc play? The scripted player walks a route, the tracks asked of the MSU-1 are compared with the list (from the original's program). YS_BUILD, YS_TAG: another build
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
T=$YSD; export T; B=${YS_BUILD:-$YS_HOME/build}; M=$YS_HOME/build_disc$YS_TAG; export M; mkdir -p $M; rm -f "${M:?}"/ys-snes*; cp $B/ys-snes.sfc $B/vars.txt $B/prog.sym $M/; for p in $YS_HOME/msu/ys-snes*; do ln -s $p $M/; done
one() { IFS=: read r s w <<< "$1"; n=d$YS_TAG$r; YS_BUILD=$M YS_AID=1 YS_MSU=$T/test/msu.lua LIMIT=${LIMIT:-280} YS_LAST=9500 TAIL=1 nice bash $T/port/run_play.sh $n $r $s > $YS_HOME/test/$n.out 2>&1
  L=$YS_HOME/test/play_$n; g=$(sed -n 's/.*: track //p' $L/msu.txt | paste -sd,); grep -q "route is done" $L/play.txt || e=" (route not finished)"; f=$(grep -c "NO FILE" $L/msu.txt); [ "$g" = "$w" ] && [ -z "$e" ] && [ $f = 0 ] && echo "disc $r: right ($g)" || echo "disc $r: WRONG, tracks $g instead of $w, $f without a file$e"; }
export -f one; printf '%s\n' ${*:-k3:k2:7,100,7 b1:a3:4,17,4,5} | xargs -P ${JOBS:-2} -I{} bash -c 'one {}'
