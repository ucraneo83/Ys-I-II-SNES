#!/usr/bin/env bash
# broken2.sh   faulty versions of Ys Book II: the scripted player or a comparison has to notice each of them (ONLY="tight crowd": only these)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
D=$YSD; P=$D/port; W=$YS_HOME/broken2; mkdir -p $W; export YS_BOOK=2
make() {   # NAME FILE PERL [FILE PERL]: a copy of the sources with one fault (and a second change), built beside the healthy one
  [ -n "$ONLY" ] && ! [[ " $ONLY " == *" $1 "* ]] && return 1; rm -rf "${W:?}/${1:?}"; mkdir -p $W/$1/build; cp -r $D/src $D/tools $W/$1/; tar -C $D -c --exclude=port/lab port | tar -C $W/$1 -x; perl -0pi -e "$3" $W/$1/$2; cmp -s $W/$1/$2 $D/$2 && { echo "$1: nothing changed"; return 1; }
  [ -n "$4" ] && { perl -0pi -e "$5" $W/$1/$4; cmp -s $W/$1/$4 $D/$4 && { echo "$1: nothing changed"; return 1; }; }
  cp $YS_HOME/ii/build/*.bin $YS_HOME/ii/build/*.areas $YS_HOME/ii/build/*.water $YS_HOME/ii/build/*.inc $YS_HOME/ii/build/*.img $W/$1/build/ 2>/dev/null; YS_SRC=$W/$1 YS_BUILD=$W/$1/build bash $W/$1/tools/build2.sh > $W/$1/build.log 2>&1; grep -q "checksum" $W/$1/build.log || { echo "$1 does not build: $(tail -1 $W/$1/build.log | cut -c1-100)"; return 1; }; }
play() {   # NAME ROUTE FROM: has to come through with the healthy ROM and to fail with the faulty one
  YS_BUILD=$W/$1/build YS_MSU=$P/exp.lua YS_EXP=99000 YS_LAST=${4:-12000} YS_AID=1 LIMIT=300 TAIL=1 YS_STUCK=2000 bash $P/play2.sh f_$1 $2 $3 > /dev/null 2>&1; L=$YS_HOME/test/play_ii_f_$1/play.txt; grep -q "the route is done" $L && echo "$1: NOT NOTICED" || echo "$1: noticed ($(tail -1 $L | cut -d'|' -f2 | cut -c1-90))"; }
faulty() {   # NAME TEXT-OF-A-TEST: noticed if the test does not say "right" / "the same"
  grep -q "WRONG\|DIFFERENT\|TRAP\|rror\|No such" <<< "$2" && echo "$1: noticed ($(grep -m1 "WRONG\|DIFFERENT\|TRAP\|rror\|No such" <<< "$2" | cut -c1-90))" || echo "$1: NOT NOTICED"; }
{ [ -z "$ONLY" ] || [[ " $ONLY " == *" canal "* ]]; } && { make canal port/conv_logic.py 's/if \(BOOK, f\) == \(2, 0x48\):/if False:/' > $W/canal.txt && play canal ii_p29 ii_r28 || echo "canal: noticed (the build refuses: $(cut -c1-60 $W/canal.txt))"; }
make triggers src/native.asm 's/(AreaEvent:[^\n]*\n)/$1  rtl\n/' && play triggers ii_p5 ii_r4
make steps src/options.asm 's/cmp #8\*4\n  bcc \@old\n  lda\.w CALMC,x\n  inc a/cmp #2*4\n  bcc \@old\n  lda.w CALMC,x\n  inc a/' && { sed "s#^B=[^;]*; \[[^;]*;#B=$W/steps/build;#" $P/calm2.sh > $W/calm2.sh; sed -i "s#T=/mnt[^;]*;#T=$D/test;#" $W/calm2.sh; bash $W/calm2.sh f_steps 0 1200 9000 2 > /dev/null 2>&1; faulty steps "$(python3 $D/test/calm2_check.py $YS_HOME/test/calm2_f_steps 5 2>&1)"; }
# the black covers share the cursor's set: scene 18 has just enough sets without that, so one is taken away while the icons are there, as if one more person stood there. Right with the sharing (tight), wrong without it (crowd)
LESS='s/(  sta\.w SPALP\+3\n)/$1  sta.w SPALP+7\n/'
ALL='s/(IconSets:[^\n]*\n)  lda #1 /$1  lda #\$000F /'          # and all four sets of the icons in use (since IconSets a menu gives back those that it does not need: one less did no harm any more, 2026-12-30)
make tight src/menu.asm "$LESS" src/ys.asm "$ALL" && case "$(bash $D/test/run_crowd.sh $W/tight/build 2>&1)" in *right) echo "tight: right, as it should be";; *) echo "tight: WRONG TEST, the healthy version fails";; esac
make crowd src/ys.asm 's/cmp #\$000C\n  bne \@plain/cmp #\$00FF\n  bne \@plain/; '"$ALL" src/menu.asm "$LESS" && faulty crowd "$(bash $D/test/run_crowd.sh $W/crowd/build 2>&1)"
make hidden src/ys.asm 's/  jsr PartSeen\n  bcs \@plain/  bra \@plain/; '"$ALL" src/menu.asm "$LESS" && faulty hidden "$(bash $D/test/run_crowd.sh $W/hidden/build 2>&1)"
make spare src/ys.asm 's/(IconSets:[^\n]*\n)  lda #1 /$1  lda #\$000F /' && faulty spare "$(bash $D/test/run_items.sh $W/spare/build 2>&1)"
# wrong rules: one point of experience too many for every enemy; a hit takes one point of life less. The player's own values have to be the original's
rule() { YS_BUILD=$W/$1/build YS_TAG=_$1 bash $P/run_lock.sh $2 > /dev/null 2>&1; faulty $1 "$(python3 $D/test/logic2_check.py $P/logic2_known.txt $2=$YS_HOME/test/lock_$2_0_$1 2>&1 | head -1)"; }
make points port/translate.py "s/(\\nMOD = WRITTEN)/\\nassert MEM['82'][0x1120] == 0x18; MEM['82'][0x1120] = 0x38\$1/" && rule points ii_s16
make hurt port/translate.py "s/(\\nMOD = WRITTEN)/\\nassert MEM['82'][0x1068] == 0x18; MEM['82'][0x1068] = 0x38\$1/" && rule hurt ii_s16
