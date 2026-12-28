#!/usr/bin/env bash
# broken2.sh   faulty versions of Ys Book II: the scripted player or a comparison has to notice each of them
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
D=$YSD; P=$D/port; W=$YS_HOME/broken2; mkdir -p $W; export YS_BOOK=2
make() {   # NAME FILE PERL: a copy of the sources with one fault, built beside the healthy one
  rm -rf "${W:?}/${1:?}"; mkdir -p $W/$1/build; cp -r $D/src $D/port $D/tools $W/$1/; perl -0pi -e "$3" $W/$1/$2; cmp -s $W/$1/$2 $D/$2 && { echo "$1: nothing changed"; return 1; }
  cp $YS_HOME/ii/build/*.bin $YS_HOME/ii/build/*.areas $YS_HOME/ii/build/*.water $YS_HOME/ii/build/*.inc $YS_HOME/ii/build/*.img $W/$1/build/ 2>/dev/null; YS_SRC=$W/$1 YS_BUILD=$W/$1/build bash $W/$1/tools/build2.sh > $W/$1/build.log 2>&1; grep -q "checksum" $W/$1/build.log || { echo "$1 does not build: $(tail -1 $W/$1/build.log | cut -c1-100)"; return 1; }; }
play() {   # NAME ROUTE FROM: has to come through with the healthy ROM and to fail with the faulty one
  YS_BUILD=$W/$1/build YS_MSU=$P/exp.lua YS_EXP=99000 YS_LAST=${4:-12000} YS_AID=1 LIMIT=300 TAIL=1 YS_STUCK=2000 bash $P/play2.sh f_$1 $2 $3 > /dev/null 2>&1; L=$YS_HOME/test/play_ii_f_$1/play.txt; grep -q "the route is done" $L && echo "$1: NOT NOTICED" || echo "$1: noticed ($(tail -1 $L | cut -d'|' -f2 | cut -c1-90))"; }
faulty() {   # NAME TEXT-OF-A-TEST: noticed if the test does not say "right" / "the same"
  grep -q "WRONG\|DIFFERENT\|TRAP\|rror\|No such" <<< "$2" && echo "$1: noticed ($(grep -m1 "WRONG\|DIFFERENT\|TRAP\|rror\|No such" <<< "$2" | cut -c1-90))" || echo "$1: NOT NOTICED"; }
make canal port/conv_logic.py 's/if \(BOOK, f\) == \(2, 0x48\):/if False:/' > $W/canal.txt && play canal ii_p29 ii_r28 || echo "canal: noticed (the build refuses: $(cut -c1-60 $W/canal.txt))"
make triggers src/native.asm 's/(AreaEvent:[^\n]*\n)/$1  rtl\n/' && play triggers ii_p5 ii_r4
make steps src/options.asm 's/cmp #8\*4\n  bcc \@old\n  lda\.w CALMC,x\n  inc a/cmp #2*4\n  bcc \@old\n  lda.w CALMC,x\n  inc a/' && { sed "s#^B=[^;]*; \[[^;]*;#B=$W/steps/build;#" $P/calm2.sh > $W/calm2.sh; sed -i "s#T=/mnt[^;]*;#T=$D/test;#" $W/calm2.sh; bash $W/calm2.sh f_steps 0 1200 9000 2 > /dev/null 2>&1; faulty steps "$(python3 $D/test/calm2_check.py $YS_HOME/test/calm2_f_steps 5 2>&1)"; }
