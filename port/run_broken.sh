#!/usr/bin/env bash
# run_broken.sh [a|b|c|d|e]   faulty versions of the ROM: the tests have to notice every one of them (a: fields, b: texts and houses, c: menus, d: doors, mines, bosses,
#   e: places only the scripted player has reached: it needs his saved games i1, n1)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
S=$YSD; W=$YS_HOME/broken; mkdir -p $W; part=${1:-abcde}
make() {   # NAME FILE PERL
  mkdir -p $W/$1; cp -r $S/src $S/tools $W/$1/; tar -C $S -c --exclude=port/lab port | tar -C $W/$1 -x; perl -0pi -e "$3" $W/$1/$2; cmp -s $W/$1/$2 $S/$2 && echo "$1: nothing changed"
  mkdir -p $W/$1/build; cp $YS_HOME/build/data.bin $YS_HOME/build/data2.bin $YS_HOME/build/data2.bin.areas $W/$1/build/
  YS_FILMS_FROM=$YS_HOME/build YS_SRC=$W/$1 YS_BUILD=$W/$1/build bash $S/port/slot.sh bash $W/$1/tools/build.sh code > $W/$1/build.log 2>&1; tail -1 $W/$1/build.log | grep -q checksum || { echo "$1 does not build"; tail -3 $W/$1/build.log; }
}
count() {   # TAG STRETCHES: pictures that differ, addresses of the logic, mask flags in houses
  t=$1; shift; bad=0; hm=0; : > $W/adr$t
  for s in "$@"; do f=$YS_HOME/test/cmp_$s$t.out
    bad=$((bad + $(awk '/frames later/ {split($0, q, " pictures, "); split(q[2], e, " "); split(q[1], p, " "); n += p[length(p)] - e[1]} END {print n + 0}' $f)))
    hm=$((hm + $(awk '/^house masks/ {n += $3} END {print n + 0}' $f)))
    grep 'first at' $YS_HOME/test/dots_$s$t/result.txt | cut -d' ' -f1 | grep -v '^2F[3-7]\|^2070\|^20[EF]\|^2C3E\|^3675\|^202[01]\|^2080\|^203[6-9BC]' >> $W/adr$t; done; }
check() {   # NAME STRETCHES: what do the tests say about it, and about the healthy ROM (its last run_compare)?
  v=$1; shift; YS_BUILD=$W/$v/build YS_TAG=_$v ROWS=3 bash $S/port/run_compare.sh "$@" > $W/$v.out 2>&1
  count "" "$@"; cp $W/adr $W/adr_healthy_$v; b0=$bad; h0=$hm; count _$v "$@"; new=$(sort -u $W/adr_$v | comm -23 - <(sort -u $W/adr_healthy_$v) | wc -l)
  r="NOT NOTICED"; [ $bad -gt $b0 ] || [ $new -gt 0 ] || [ $hm -gt $h0 ] && r=noticed
  echo "$v: $r - $bad pictures differ (healthy: $b0), $new more addresses of the logic, $hm mask flags in houses (healthy: $h0)"; }
play() {   # NAME ROUTE FROM STOP: the scripted player with the healthy ROM and with the faulty one; STOP = a text of the log up to which he has to come
  for v in healthy $1; do b=$YS_HOME/build; [ $v = healthy ] || b=$W/$1/build; YS_BUILD=$b YS_AID=1 LIMIT=${PLAYLIMIT:-280} YS_LAST=9500 bash $S/port/run_play.sh b_$2_$v $2 $3 > $W/play_$1_$v.out 2>&1; grep -q "done: $4" $YS_HOME/test/play_b_$2_$v/play.txt && eval ok_$([ $v = healthy ] && echo h || echo f)=yes || eval ok_$([ $v = healthy ] && echo h || echo f)=no; done
  [ $ok_h = yes ] && [ $ok_f = no ] && echo "$1: noticed (route $2: $(tail -1 $YS_HOME/test/play_b_$2_$1/play.txt | cut -d'|' -f2 | cut -c1-70))" || echo "$1: NOT NOTICED (healthy comes through: $ok_h, faulty: $ok_f)"; }
opening() {   # NAME: how a wide window opens over a portrait, every single picture of 26 (frame 30374 on)
  R=$YS_HOME/reference; s=20261021_235328; L=$YS_HOME/loop/book.pics; [ -f $L/done_1 ] || { $R/PCERecomp/build/pce_trace --frame --input $R/YsRecomp/games/ys/sessions/session_$s.txt --bram $R/YsRecomp/games/ys/sessions/session_$s.brm --every 1 $L --every-from 30374 $R/ys_cue/ys.cue 30400 $L/last.ppm > /dev/null 2>&1; touch $L/done_1; }
  for v in healthy $1; do b=$YS_HOME/build; [ $v = healthy ] || b=$W/$1/build; YS_BUILD=$b YS_TAG=_o$v bash $S/port/run_dots.sh book session_$s 1 1040 1170 > $W/opening_$v.out 2>&1; done
  q() { sed -n 's/.*later: \([0-9]*\) pictures, \([0-9]*\) equal.*/\1 \2/p' $W/opening_$1.out | head -1; }; set -- $1 $(q healthy) $(q $1)
  [ $(($2 - $3)) -lt $(($4 - $5)) ] && echo "$1: noticed (opening of a window: $(($4 - $5)) of $4 pictures differ, healthy $(($2 - $3)) of $2)" || echo "$1: NOT NOTICED ($*)"; }
export -f make; export S W
if [[ $part == *a* ]]; then
  make masks src/ys.asm 's/ora #\$1000                    ; behind it/ora #\$2000/' &
  make speed port/translate.py "s/(\\nMOD = WRITTEN)/\\nMEM['81'][0x19C0] ^= 0; MEM['81'][0x19BC:0x19BF] = bytes([0xA9, 0x0B, 0xEA])\$1/" &
  make layer port/translate.py "s/(\\nMOD = WRITTEN)/\\nMEM['80'][0x12D9:0x12DB] = bytes([0x89, 0x00])\$1/" & wait
  check masks field & check speed field & check layer rare1 rare2 & wait
fi
if [[ $part == *b* ]]; then
  make words src/window.asm 's/\+ asl a\n  sta\.w WWORD\n  lda #GLYPHS/+ inc a\n  asl a\n  sta.w WWORD\n  lda #GLYPHS/' &       # every letter is the next one
  make parts src/ys.asm 's/\+ jmp \@part/+ rts/' & wait                                                                         # only the first part of a picture
  make cover src/ys.asm 's/  sta house\n  sta\.w WOPEN/  sta house\n  nop/' &                                                               # masks in houses look at the map
  make vblank src/ys.asm 's/VBYTES 2560/VBYTES 6000/' & wait                                                                   # too much for one vertical blank
  check words plains & check parts elder & check cover store & wait; check vblank elder
fi
if [[ $part == *c* ]]; then
  make icons src/menu.asm 's/lda #\$1A  /lda #\$19  /' &                              # icons in wrong colours
  make place src/menu.asm 's/  adc #4\n  sta\.b \$48/  adc #6\n  sta.b \$48/' &        # the original's cursor goes on by the wrong amount
  make text src/window.asm 's/  beq \@rom\n  cmp\.b \$67/  bra \@rom\n  cmp.b \$67/' & wait       # texts that the program changes come from the ROM
  make saves src/menu.asm 's/  \.ACCU 8\n- lda\.l SRAM,x\n  sta\.w \$3088,y/  .ACCU 8\n- lda.l SRAM+1,x\n  sta.w \$3088,y/' & wait          # a saved game read from the wrong place
  check icons equip & check place chest & check text wing & wait; check saves load
fi
if [[ $part == *d* ]]; then
  make doors src/map.asm 's/  jsr WinMapAgain\n\@unseen:/\@unseen:/' &                                 # a door opens, but nobody draws it
  make light src/ys.asm 's/(  \.db 255,255, )3,8(, 2,9, 1,10, 1,10, 1,10, 1,10, 1,10, 1,10, 2,9, 3,8, 255,255\n\nDarkRow)/$1."4,8".$2/e' & wait      # one cell of the light is missing
  make solid src/native.asm 's/  cmp\.l MASKST,x\n  beq \@skip/  cmp.l MASKST,x\n  bra \@skip/' &       # masks that cover everything never get written
  make apart src/native.asm 's/\@wl:\n  \.dw 1, 1, 3, 3, 3/\@wl:\n  .dw 0, 0, 0, 0, 0/' & wait          # somebody half in the light is hidden, too
  make fades src/map.asm 's/  lda\.b \$00\n  and #\$00FF\n  sta\.w DISM/  lda.b \$01\n  and #\$00FF\n  sta.w DISM/' &     # the boss dissolves with the wrong mask
  make story src/ys.asm 's/  jsr StoryRows\n//' &                                                          # rooms stay as they were before the story changed them
  wait
  YS_BUILD=$W/story/build YS_TAG=_story bash $S/port/run_storymap.sh | tail -1 | grep -q ' 0 wrong' && echo 'story: NOT NOTICED' || echo 'story: noticed (run_storymap.sh)'
  check doors door & check light dark0 & wait; check solid dark8 & check apart dark8 & wait; check fades boss10
fi
if [[ $part == *e* ]]; then
  make voice src/load.asm 's/  cmp\.w \$2E49\n  beq \+\n  inc a\n/  cmp.w \$2E49\n  nop\n  nop\n  inc a\n/' &              # after a spoken text the pictures of the area are not found (Goban, the prisoner, Luta Gemma)
  wait
  make covers src/ys.asm 's/  cmp #MCOVER\n  beq \@solid\n/  cmp #MCOVER\n  bra \@mixed\n/' &                                  # every cell of a window over a portrait loads its own picture
  mkdir -p $W/reah; cp -r $S/src $S/tools $W/reah/; tar -C $S -c --exclude=port/lab port | tar -C $W/reah -x; perl -0pi -e 's/if d >= 0x6000 and BOOK == 1: continue/if d >= 0x6000 or d == 0x506: continue/' $W/reah/port/conv_logic.py       # Reah's portrait is missing
  YS_SRC=$W/reah YS_BUILD=$W/reah/build bash $W/reah/tools/build.sh > $W/reah/build.log 2>&1 || echo "reah does not build"; wait
  make tempo src/sound.spc 's/mov \$FA, #133/mov \$FA, #150/'; YS_BUILD=$W/tempo/build YS_TAG=_tempo JOBS=1 bash $S/test/run_sound.sh music2 | grep -q " 0 wrong" && echo "tempo: NOT NOTICED" || echo "tempo: noticed (run_sound.sh)"      # the sound chip's driver runs too slowly
  make chunk src/stream.asm 's/adc #102/adc #99/'; YS_BUILD=$W/chunk/build YS_TAG=_chunk JOBS=1 YS_CASES=loop bash $S/test/run_stream.sh 3 | grep -q "WRONG" && echo "chunk: noticed (run_stream.sh)" || echo "chunk: NOT NOTICED"      # every third byte of the music from the cartridge comes from the wrong place
  make speech port/hooks.txt 's/80:414D native VoicePlay[^\n]*\n//'; YS_BUILD=$W/speech/build YS_TAG=_speech JOBS=1 bash $S/test/run_disc.sh k3:k2:7,100,7 | tee $W/speech.out | grep -q "right" && echo "speech: NOT NOTICED" || echo "speech: noticed ($(cut -c1-70 $W/speech.out))"      # the prisoner speaks with a piece of music
  play voice j1 i1 "save staircase" & [ "${JOBS:-2}" = 1 ] && wait; play reah n2 n1 "save reah" & [ "${JOBS:-2}" = 1 ] && wait; opening covers & wait      # JOBS=1: one after the other
fi
