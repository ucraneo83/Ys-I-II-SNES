#!/usr/bin/env bash
# run_boss_speed.sh [NAME]   steps of the game a second in the boss fights (60 = full speed), and lines of the screen per step by part of the program. The scripted player goes on from the saved games of
# play1.sh and chain.sh, so both have to have run once. W="book:stretch:save before:experience ..." picks fights, YS_B1 and YS_B2 other builds, LEAST (default 50) = so many steps on average or it says SLOW.
# 2026-12-30: the first boss had 37 (the maintainer felt it; a playthrough alone does not show it). 2026-12-31: all seven bosses of Ys II; before only its first one was measured, and the last had 38
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
case "$1" in */*) echo "'$1' is a name for the result, not a build: builds go in with YS_B1= and YS_B2= (without them the released ones in $YS_HOME/build are measured)"; exit 2;; esac
export OMP_NUM_THREADS=1 JOBS=${JOBS:-2}; P=$YSD/port; T=$YS_HOME/test; R=$T/bspd_${1:-now}; mkdir -p $R; cd $P; ulimit -v $((1536 * 1024))
{ echo "do"; cat exp.lua; echo; echo "end do"; sed 's/f % 120 == 0/f % 60 == 0/; s/(n - last) \/\/ 2/n - last/' speed.lua; echo; echo "end"; } > $R/both.lua
one() { # book stretch from exp
  export YS_BOOK=$1; if [ $1 = 1 ]; then B=${YS_B1:-$YS_HOME/build}; N=bs_$2; G=$3; else B=${YS_B2:-$YS_HOME/ii/build}; N=ii_bs_$2; G=$3; fi
  LIFE=; [ $2 = p4 ] && LIFE=YS_LIFE=250
  env $LIFE YS_BUILD=$B YS_MSU=$R/both.lua YS_EXP=$4 YS_LAST=60000 YS_AID=1 YS_STUCK=2000 LIMIT=400 TAIL=1 bash run_play.sh $N $2 $G > $R/$2.txt 2>&1
  cp $T/play_$N/speed.txt $R/$2_speed.txt; cp $T/play_$N/play.txt $R/$2_play.txt; python3 $P/../test/boss_speed.py $R $1 $2; }
for w in ${W:-1:b1:y_a3:380 2:ii_p6:ii_r5:0 1:d1:y_c3:710 1:g3:y_g2:1610 1:l4:y_l3:3525 1:m2:y_m1:4320 1:p3:y_p2:7855 1:p4:y_p3b:10070 2:ii_p18:ii_r17:60000 2:ii_p22:ii_r21:74000 2:ii_p31:ii_r30:99000 2:ii_p34:ii_r33:99000 2:ii_p42:ii_r41:99000 2:ii_p45:ii_r44:99000}; do IFS=: read a b c d <<< "$w"; one $a $b $c $d; done
