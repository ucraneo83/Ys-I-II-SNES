; Options of ours, kept in the battery memory behind the saved games.
; NPC STEPS: people change their step every 2 to 5 pictures, as on the PC-Engine; CALM = every 8. They walk just as fast. Only the picture that is shown changes, the logic knows nothing of it.
; Who is meant: everybody without life of his own (monsters have some), wherever he is. What changes more slowly (gestures, somebody who stands) is shown as it is.
.DEFINE CALM    $1B79           ; 1 = calm steps
.DEFINE MROW    $1B7A           ; line of the title menu: 0 continue, 1 new game, 2 steps (2 bytes)
.DEFINE NOSAVE  $1B7E           ; 1 = there is no saved game: no line CONTINUE (2)
.DEFINE CALMP   $1B80           ; per figure: the picture the logic wants
.DEFINE CALMC   $1BC0           ; the step that is shown (bits 0-1), and when it began
.DEFINE CALMW   $7F6920         ; when the logic changed the picture last (bits 1-7); bit 0: it does so quickly, he walks
.DEFINE CALMT   $7F6960         ; his task
.DEFINE OPTS    $701FF0         ; $5A, CALM, CALM reversed
; L and R (Quick): another thing into his hand, in Ys II also another magic, without the menu. By the menu's rules: only what he has, in its order, and only where the original would open its menu
.DEFINE QWAY    $0596           ; 1 = the next thing, $FF = the one before
.DEFINE QPL     $0597           ; place in the inventory
.IF BOOK == 2
.DEFINE PLACES  $0535           ; the inventory's table: 3 bytes for each of its places, the first one is the thing
.DEFINE PLACEN  40
.ELSE
.DEFINE PLACES  $0529
.DEFINE PLACEN  30
.ENDIF
.BASE $A0
.BANK 5 SLOT 0
.SECTION "options" SEMIFREE
.ACCU 8
.INDEX 8
Quick:                          ; from his task (hooks.txt), just before it looks for the menu's button: 8 bits, data bank $7E, direct page 0. Keeps X
  lda.w QKEY
  bne +
  rtl
+ phx
  pha
  stz.w QKEY
  lda.l BOOT+4                  ; (in the tests L and R go to other scenes)
  cmp #$A5
  beq @no
  lda.w $3080                   ; as for the menu
  cmp #4
  bcc @no
  pla
.IF BOOK == 2
  and #$20
  bne @magic
  lda #1
.ELSE
  and #$20                      ; L: back
  beq +
  lda #$FF
  bra ++
+ lda #1
++
.ENDIF
  sta.w QWAY
  lda.w $2C76
  sta.w QPL
  ldy #PLACEN
@thing:
  lda.w QPL                     ; (nothing in his hand: $FF)
  clc
  adc.w QWAY
  cmp #PLACEN
  bcc @in
  lda #0
  bit.w QWAY
  bpl @in
  lda #PLACEN-1
@in:
  sta.w QPL
  asl a
  adc.w QPL
  tax
  lda.l IMG82+PLACES,x
  jsr @has
  bcs @take
  dey
  bne @thing
@end:
  plx
  rtl
@no:
  pla
  plx
  rtl
@take:
  cmp.w $2C75                   ; it is his only one
  beq @end
  sta.w $2C75
  lda.w QPL
  sta.w $2C76
  lda #2                        ; the original does this when its inventory closes
  sta.w $221F
@sound:
  lda #$13                      ; as in the menu
  jsl Sound
  plx
  rtl
@has:                           ; carry set: he has thing A; keeps A and Y
  pha
  phy
  tay
  and #7
  tax
  lda.l @bits,x
  pha
  tya
  lsr a
  lsr a
  lsr a
  tax
  pla
  and.w $2ABF,x
  cmp #1
  ply
  pla
  rts
@bits:
  .db $80, $40, $20, $10, 8, 4, 2, 1
.IF BOOK == 2
@magic:
  ldy #6
  lda.w $2C74                   ; (none: $FF)
@spell:
  inc a
  cmp #6
  bcc +
  lda #0
+ sta.w QPL
  clc
  adc #18                       ; its number among the things
  jsr @has
  bcs @cast
  lda.w QPL
  dey
  bne @spell
  bra @end
@cast:
  lda.w QPL
  cmp.w $2C74
  beq @end
  sta.w $2C74
  jsl F81_74C3                  ; what the original does when its equipment closes: how he looks, his strength
  jsl F82_6F8B
  bra @sound
.ENDIF
OptLoad:                        ; 8-bit A, data bank with low RAM
  stz.w CALM
  lda.l OPTS
  cmp #$5A
  bne +
  lda.l OPTS+1
  eor.l OPTS+2
  cmp #$FF
  bne +
  lda.l OPTS+1
  and #1
  sta.w CALM
+ rtl
OptSteps:                       ; the other one, and keep it
  lda.w CALM
  eor #1
  sta.w CALM
  sta.l OPTS+1
  eor #$FF
  sta.l OPTS+2
  lda #$5A
  sta.l OPTS
  rtl
.ACCU 16
.INDEX 16
CalmStep:                       ; tmp = picture of figure X -> the one to show; the data bank is $7E
  phy
  lda.l CALMT,x
  and #$00FF
  cmp #48
  bcs @find
  tay
  sep #$20
  .ACCU 8
  txa
  cmp.w $2736,y                 ; still his?
  bne @find
  lda.w $2676,y
  bne @known
@find:
  sep #$20
  ldy #47
  txa
- cmp.w $2736,y
  bne +
  lda.w $2676,y                 ; (0: that task is over)
  bne @found
  txa
+ dey
  bpl -
  jmp @out
@found:
  tya
  sta.l CALMT,x
@known:
  lda.w $28E6,y                 ; life: a monster
  bne @leave
  lda.w $28B6,y                 ; how fast he goes: 3 to 8, in the harbour $20. Others are parts of the last boss
  beq @leave
  cmp #$21
  bcc @person
@leave:
  jmp @out
@person:
  lda.w $2241                   ; (counts the pictures)
  asl a
  sta tmp2
  lda.l CALMW,x
  and #$FE
  sta tmp2+1
  lda tmp2
  sec
  sbc tmp2+1                    ; since the last change, times 2
  sta tmp2+1
  lda tmp
  cmp.w CALMP,x
  beq @held
  eor.w CALMP,x                 ; another way to look, or another gesture?
  and #$FC
  pha
  lda tmp
  sta.w CALMP,x
  lda 1,s
  and #$F0                      ; (16 pictures belong to one way to go: from a walk to a gesture, not a turn)
  bne @slow
  lda tmp2+1
  cmp #8*2
  bcs @slow
  pla
  lda tmp2
  ora #1
  sta.l CALMW,x
  bra @show
@slow:
  lda tmp2
  sta.l CALMW,x
  pla
  beq @show
  lda tmp2                      ; then at once
  asl a
  sta tmp2+1
  lda tmp
  and #3
  ora tmp2+1
  sta.w CALMC,x
  bra @show
@held:
  lda tmp2+1
  cmp #8*2
  bcc @show
  lda tmp2                      ; for so long: he stands
  sbc #8*2
  sta.l CALMW,x
@show:
  asl tmp2
  lda.w CALMC,x
  and #$FC
  sta tmp2+1
  lda tmp2
  sec
  sbc tmp2+1
  sta tmp2+1                    ; since the last step that was shown, times 4
  lda.l CALMW,x
  lsr a
  bcs @walks
  lda.w CALMC,x
  eor tmp
  and #3
  beq @right
  lda tmp2+1
  cmp #8*4
  bcc @old
  lda tmp
  and #3
  ora tmp2
  sta.w CALMC,x
  bra @out
@right:
  lda tmp2+1
  cmp #32*4                     ; (the time has 6 bits: it must not come round)
  bcc @out
  lda tmp2
  sbc #16*4
  sta tmp2+1
  lda tmp
  and #3
  ora tmp2+1
  sta.w CALMC,x
  bra @out
@walks:
  lda tmp2+1
  cmp #8*4
  bcc @old
  lda.w CALMC,x
  inc a
  and #3
  ora tmp2
  sta.w CALMC,x
@old:
  lda.w CALMC,x
  and #3
  sta tmp2
  lda tmp
  and #$FC
  ora tmp2
  sta tmp
@out:
  rep #$20
  .ACCU 16
  ply
  rtl
.ENDS
