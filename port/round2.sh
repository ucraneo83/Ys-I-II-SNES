#!/usr/bin/env bash
# round2.sh [PART ...]   the full test round of Ys Book II (~/ys/ii/build), in parts that can be run one by one (default: all). What each part says goes to ~/ys/test/round2/PART.txt, the verdicts to summary.txt
#   build   the ROM's checksum, Ys I still the released one; nothing left out in the build
#   title   the title in every way, against the console; the screen of the copyrights; what follows the last cutscene
#   calm    the people's calm steps in six scenes
#   play    the scripted player from NEW GAME to the end, stretch by stretch, every one going on from the saved game of the one before
#   logic   29 recorded stretches: the original's memory against ours after every step
#   dots    the same stretches: pictures dot by dot
#   scenes  every scene is entered once: none stops
#   saves   saved from the menu and gone on with, in every scene that has routines for saved games
#   films   the cutscenes on the SNES against the original
#   sound   the sounds of every set against the original's sound chip; the CD's pieces, a long run over the loop and the bell in Snes9x
#   msu     the optional soundtrack in Snes9x: every scene's song, songs without a file, every cutscene
#   speed   steps a second along the way of some stretches
#   broken  faulty versions of the ROM: the tests have to notice them
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
export YS_BOOK=2 YS_BUILD=$YS_HOME/ii/build OMP_NUM_THREADS=1; D=$YSD; P=$D/port; R=$YS_HOME/test/round2; mkdir -p $R; S=$R/summary.txt; cd $P; ulimit -v $((1536 * 1024))
say() { echo "$(date +%H:%M) $*" | tee -a $S; }
[ $# -eq 0 ] && { set -- build title calm play logic dots scenes saves films sound msu speed broken; : > $S; }
crc() { python3 -c "import zlib,sys; print('%08X' % zlib.crc32(open(sys.argv[1],'rb').read()))" "$1"; }
stretch() {   # NUMBER -> experience for this stretch (port/exp.lua)
  case $1 in 1) echo 0;; 2|3) echo 14000;; 4) echo 20000;; 5) echo 24000;; 6) echo 28000;; 7|8) echo 32000;; 9) echo 36000;; 10|11) echo 40000;; 12) echo 44000;; 13) echo 48000;; 14) echo 52000;; 15|16|17|18) echo 60000;; 19|20) echo 66000;; 21) echo 70000;; 22) echo 74000;; 23) echo 80000;; 24|25) echo 84000;; 26|27) echo 88000;; 28) echo 92000;; 29) echo 96000;; *) echo 99000;; esac; }
for part in "$@"; do O=$R/$part.txt; : > $O; case $part in
build) say "build: Ys II $(crc $YS_BUILD/ys-snes.sfc), Ys I $(crc $YS_HOME/build/ys-snes.sfc); error lines in the build: $(grep -c 'asm:[0-9]*:' $YS_HOME/ii/build.out)";;
play) chain() {          # FIRST LAST START NAME: stretch by stretch, every one goes on from the saved game of the one before
      from=$3; for n in $(seq $1 $2); do [ $n -lt ${YS_FIRST:-1} ] && { from=ii_r$n; continue; }
        e=(LIMIT=590 YS_STUCK=2000); [ $n = 46 ] && e=(LIMIT=1000 YS_STUCK=20000 YS_FILM_END=1); env "${e[@]}" YS_MSU=$P/exp.lua YS_EXP=$(stretch $n) YS_LAST=60000 YS_AID=1 TAIL=3 bash play2.sh r$n ii_p$n $from >> $O.$4 2>&1; L=$YS_HOME/test/play_ii_r$n/play.txt
        if grep -q "the route is done" $L; then echo "$n ok" >> $R/play.done; from=ii_r$n; else say "play: stretch $n STOPPED: $(tail -1 $L | cut -c1-160)"; break; fi; done; }
    all=$(ls routes/ii_p*.txt | wc -l); half=${YS_HALF:-22}; [ ${YS_FIRST:-1} = 1 ] && : > $R/play.done; : > $O.a; : > $O.b; chain 1 $half new a & A=$!; [ "${JOBS:-2}" = 1 ] && wait $A; chain $((half + 1)) $all ii_p$half b & wait          # two chains side by side: from NEW GAME, and from the saved game with which the first one ended when it was played before
    say "play: $(sort -u $R/play.done | wc -l) of $all stretches"; tail -4 $YS_HOME/test/play_ii_r$all/play.txt | cut -c1-120 | tee -a $S; grep -l "TRAP\|RUNAWAY\|no colour set" $YS_HOME/test/play_ii_r*/play.txt | sed 's/^/TRAP in /' | tee -a $S;;
title) { for w in whole quick idle continue; do YS_EVERY=$([ $w = whole ] && echo 23 || echo 0) bash $D/test/run_title.sh 2 $w; done; python3 $D/test/title_check.py $YS_HOME/test/title_2_whole; python3 $D/test/title_solid.py; YS_BUILD= TAIL=1 bash $D/test/run_wide.sh; bash after.sh; } >> $O 2>&1; say "title:"; cut -c1-160 $O >> $S;;
calm) for q in "rance 0 1500" "ramia 18 1500" "bridge 17 1200" "refuge 27 1500" "hall 32 1500" "boss 33 900"; do set -- $q; bash calm2.sh $1 $2 $3 9000 2 > /dev/null; echo "$1: $(python3 $D/test/calm2_check.py $YS_HOME/test/calm2_$1 $([ $1 = hall -o $1 = boss ] && echo 0 || echo 1) | tail -1)"; done >> $O 2>&1; say "calm:"; cat $O >> $S;;
logic) for n in $(grep -o '^ii_[a-z0-9]*' windows2.txt); do LINES_MAX=8 bash win2.sh $n; done >> $O 2>&1; say "logic: $(grep -c '^===' $O) stretches"; a=(); for n in $(grep -o '^ii_[a-z0-9]*' windows2.txt); do a+=("$n=$YS_HOME/test/lock_${n}_0"); done; python3 $D/test/logic2_check.py logic2_known.txt "${a[@]}" | cut -c1-170 | tee -a $S;;
dots) bash pic2.sh $(grep -o '^ii_[a-z0-9]*' windows2.txt) >> $O 2>&1; say "dots: $(grep -c 'equal' $O) results"; awk '/^===/ {n = $2; next} /equal/ {print "   " n ": " $0}' $O | cut -c1-150 >> $S; bash $D/test/run_crowd.sh | tee -a $S;;
scenes) MAX=500 bash scan2.sh >> $O 2>&1; say "scenes: $(grep 'scenes seen' $O); traps: $(grep -c -i 'trap' $O)";;
saves) bash $D/test/run_resave.sh 1 4 5 6 7 8 11 12 14 15 16 18 19 20 21 22 23 24 25 26 27 28 29 30 32 34 44 47 >> $O 2>&1; say "saves: $(grep -c 'the same' $O) scenes the same, $(grep -c DIFFERENT $O) different"; grep DIFFERENT $O | cut -c1-170 >> $S;;
films) for f in "two0 201 0 120 0 8200" "two1 92622 1 60 0 4280" "two2 201 2 120 0 10180" "two3 201 3 240 0 13200"; do echo "== $f"; LIMIT=500 bash $D/test/run_film_test.sh $f; done >> $O 2>&1; python3 $D/test/names_check.py $YS_HOME/test/film_two3 >> $O 2>&1; say "films:"; grep "film:\|names:\|WRONG\|==" $O | cut -c1-170 >> $S;;
sound) { [ -s $YS_BUILD/drums.bin ] && bash $D/test/run_sound2d.sh $YS_BUILD || LIMIT=700 bash $D/test/run_sound2.sh; } >> $O 2>&1; T=$YS_HOME/test/snes9x2; mkdir -p $T; cp $YS_BUILD/ys-snes.sfc $T/; SECS=45 python3 $D/test/snes9x_run.py $T/ys-snes.sfc $T 8 9 10 11 12 13 14 15 16 17 20 > $T/run.txt 2>&1; { if [ -s $YS_BUILD/drums.bin ]; then python3 $D/test/drum_drift.py $(for n in 8 9 10 11 12 13 14 15 16 17 20; do echo $n $T/snes9x_$n.wav; done); else YS_STREAM=$YS_HOME/stream2 YS_CUT=2300 python3 $D/test/wave_check.py $T 8 9 10 11 12 13 14 15 16 17 20; fi; YS_STREAM=$YS_HOME/stream2 python3 $D/test/tone_check.py $T 8 9 10 11 12 13 14 15 16 17 20; python3 $D/test/long2.py $T/ys-snes.sfc 10 150; python3 $D/test/long2.py $T/ys-snes.sfc 9 80 1; python3 $D/test/long2.py $T/ys-snes.sfc 17 200; python3 $D/test/long2.py $T/ys-snes.sfc 13 120 1; python3 $D/test/long2.py $T/ys-snes.sfc 14 120 1; python3 $D/test/bell.py $T/ys-snes.sfc; } 2>&1 | grep -v Map_ >> $O; say "sound:"; cut -c1-150 $O >> $S;;
msu) { N="Ys Book II"; YS_BOOK=2 python3 $D/test/msu_check.py $YS_BUILD/ys-snes.sfc $YS_BUILD/vars.txt $YS_HOME/msu_pack/2 "$N" $YS_HOME/lab/msur2 48; YS_BOOK=2 python3 $D/test/msu_films.py $YS_BUILD/ys-snes.sfc $YS_BUILD/vars.txt $YS_HOME/msu_pack/2 "$N" $YS_HOME/lab/msur2; } 2>&1 | grep "right\|WRONG\|pieces heard" >> $O; say "the optional soundtrack: $(grep -c right $O) right, $(grep -c WRONG $O) wrong"; grep WRONG $O | cut -c1-170 >> $S;;
speed) for n in ${YS_SPEED:-2 5 12 16 19 26 32 35}; do YS_MSU=$P/speed.lua YS_LAST=9000 YS_AID=1 LIMIT=200 TAIL=1 bash play2.sh v$n ii_p$n $([ $n = 1 ] && echo new || echo ii_r$((n - 1))) > /dev/null 2>&1; awk -v n=$n '$1 > 600 {s = $7; a[s >= 57 ? "full" : s >= 45 ? "45-56" : s >= 30 ? "30-44" : "under 30"]++; k++} END {printf "stretch %d:", n; for (i in a) printf " %s %d%%", i, 100 * a[i] / k; print ""}' $YS_HOME/test/play_ii_v$n/speed.txt; done >> $O 2>&1; say "speed (steps a second; the original: 60):"; cat $O >> $S;;
broken) bash broken2.sh >> $O 2>&1; say "faulty ROMs: $(grep -c ': noticed' $O) noticed, $(grep -c 'NOT NOTICED\|^[a-z]* does not build\|nothing changed\|WRONG TEST' $O) not"; cut -c1-150 $O >> $S;;
esac; done; echo; cat $S
