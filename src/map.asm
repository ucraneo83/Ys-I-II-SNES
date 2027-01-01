; Doors: the original changes tiles of the map it has unpacked in memory. Our maps stay in the ROM and are reached through a table with the address of
; every row (ROWLO, ROWBK), so a row that changes is copied to RAM and the table points there. A new scene starts with the ROM's rows again.
; And the end of a boss: his pictures dissolve. Called with JSL from the translated logic: 8-bit registers, direct page 0, data bank $7E.
.DEFINE ROWN    $0543           ; rows in RAM: 32 at $7F:0000 (the map window of a new scene, free afterwards), 28 at $7F:A400
.DEFINE ROWMAX  60
.DEFINE MPN     $0568
.DEFINE MPX     $056A
.DEFINE MPI     $056C
.DEFINE DISON   $056E           ; 1 = the pictures DISLO to DISHI-1 of the original's sprite cells dissolve
.DEFINE DISLO   $0570
.DEFINE DISHI   $0572
.DEFINE DISM    $0574           ; the mask of this step, 0 = nothing is left
.DEFINE DISST   $0576           ; number of the step
.DEFINE DISTAB  $0578           ; 9 words: the mask turned by 0-8 bits, in both bytes
.DEFINE DISMVN  $0590           ; block copy with a bank of our choice
.DEFINE DISOK   $7F68A0         ; per picture: the step it was made for last
.DEFINE DISBUF  $C000           ; in bank $7F: 128 pictures

.BASE $A0
.BANK 5 SLOT 0
.ORG $4000
.SECTION "map" FORCE
.ACCU 8
.INDEX 8
MapPut:                         ; A tiles from ($10) to the cells from $3A, $3B on (seen from the camera); $10 goes on
  sta.w MPN
  stz.w MPN+1
  stz.w WWORD                   ; counts the tiles that change
  lda.b $11                     ; the area's own page 3 lies at $E000
  pha
  cmp #$60
  bcc +
  cmp #$80
  bcs +
  ora #$80
  sta.b $11
+ rep #$30
  .ACCU 16
  .INDEX 16
  lda.b $3A
  and #$00FF
  cmp #$0080
  bcc +
  ora #$FF00
+ clc
  adc.b $63
  sta.w MPX
  lda.b $3B
  and #$00FF
  cmp #$0080
  bcc +
  ora #$FF00
+ clc
  adc.b $65
  cmp.w DPAGE+maph
  bcs @end
  asl a
  tax
  jsr RowRam
  bcs @end
  ldy #0
@tile:
  sty.w MPI
  lda.w MPX
  clc
  adc.w MPI
  ldx.w DPAGE+ring
  beq +
  and #$00FF
+ cmp.w DPAGE+mapw
  bcs @next
  clc
  adc.w DPAGE+mptr
  tax
  sep #$20
  .ACCU 8
  lda ($10),y
  cmp.l $7F0000,x
  beq +
  sta.l $7F0000,x
  inc.w WWORD
+ rep #$20
  .ACCU 16
@next:
  iny
  cpy.w MPN
  bne @tile
@end:
  sep #$30
  .ACCU 8
  .INDEX 8
  pla
  sta.b $11
  lda.b $3B                     ; the picture: these columns of this row are new (window.asm), if a tile has changed or something lay over them (the last boss of Ys II puts his whole room there again and again, as it is: 38 steps a second)
  sta.w WY
  lda.b $3A
  clc
  adc.w MPN
  dec a
  bmi @unseen                   ; all of it left of the camera
  cmp #48
  bcc +
  lda #47
+ tax
  lda.b $3A
  bpl +
  lda #0
+ cmp #48
  bcs @unseen
  jsr WinMapAgain
@unseen:
  lda.b $10
  clc
  adc.w MPN
  sta.b $10
  bcc +
  inc.b $11
+ rtl

.ACCU 16
.INDEX 16
RowRam:                         ; X = row * 2 -> mptr = its address in bank $7F; carry: no room
  lda.w ROWBK,x
  and #$00FF
  cmp #$007F
  beq @there
  lda.w ROWN
  and #$00FF
  cmp #ROWMAX
  bcs @full
  cmp #32
  bcc +
  adc #$A4-32-1                 ; (carry set)
+ xba
  pha
  lda.w ROWLO,x                 ; copy it
  sta.w DPAGE+mptr
  lda.w ROWBK,x
  sta.w DPAGE+mptr+2
  pla
  sta.w ROWLO,x
  sta.w MPI
  lda #$007F
  sta.w ROWBK,x
  phx
  phd
  lda #DPAGE
  tcd
  ldx.w MPI
  ldy #0
- lda [mptr],y
  sta.l $7F0000,x
  inx
  inx
  iny
  iny
  cpy mapw
  bcc -
  pld
  plx
  sep #$20
  .ACCU 8
  inc.w ROWN
  rep #$20
  .ACCU 16
@there:
  lda.w ROWLO,x
  sta.w DPAGE+mptr
  clc
  rts
@full:
  sec
  rts

; --- a beaten boss: 8 steps; in each the original masks all bytes of his pictures in the video memory with a mask that turns by one bit per byte
.ACCU 8
.INDEX 8
Dissolve:                       ; A = high byte of their address, X = their size / 256 words, $00 = the mask
  stx.w DISHI
  stz.w DISHI+1
  rep #$30
  .ACCU 16
  .INDEX 16
  and #$00FF
  asl a
  asl a
  sta.w DISLO                   ; in cells of 64 words
  lda.w DISHI
  asl a
  asl a
  cmp #128
  bcc +
  lda #128
+ clc
  adc.w DISLO
  sta.w DISHI
  lda.w DISON
  bne +
  stz.w DISST
  ldx #126                      ; the first step
  lda #0
- sta.l DISOK,x
  dex
  dex
  bpl -
+ inc.w DISST
  lda #1
  sta.w DISON
  lda.b $00
  and #$00FF
  sta.w DISM
  sep #$20
  .ACCU 8
  ldx #0
- sta.w DISTAB,x
  sta.w DISTAB+1,x
  cmp #$80
  rol a
  inx
  inx
  cpx #18
  bne -
  sep #$30
  .INDEX 8
  rtl

.ACCU 16
.INDEX 16
DisCell:                        ; from GetCell (ys.asm: 16 bits, its direct page, data bank $7E): picture gcell as it looks in this step -> gsrc, gbank
  lda gcell
  and #$01FC
  tax
  lda.l BLOCKS+2,x
  and #$00FF
  xba
  ora #$007F                    ; mvn $7F, bank; rtl
  sta.w DISMVN+1
  lda #$5454
  sta.w DISMVN-1
  sep #$20
  .ACCU 8
  lda #$6B
  sta.w DISMVN+3
  rep #$20
  .ACCU 16
  lda gcell
  and #3
  xba
  lsr a
  clc
  adc.l BLOCKS,x
  pha                           ; source
  lda gcell
  sec
  sbc.w DISLO
  tax
  sep #$20
  .ACCU 8
  lda.w DISST
  sta.l DISOK,x
  rep #$20
  .ACCU 16
  txa
  xba
  lsr a
  clc
  adc #DISBUF
  sta gsrc
  tay
  lda #$007F
  sta gbank
  plx
  lda #127
  phb
  jsl $7E0000+DISMVN
  ldx #0                        ; (data bank is $7F now) eight lines, the same in the upper and the lower half
@line:
  lda.l $7E0000+DISTAB,x        ; right tiles
  sta tmp
  lda.l $7E0000+DISTAB+2,x      ; left ones: the byte after them in the original's memory
  sta tmp2
  phx
  txa
  clc
  adc gsrc
  tax
.REPT 2 INDEX H
.REPT 2 INDEX P
  lda.w $0000+H*64+P*16,x
  and tmp2
  sta.w $0000+H*64+P*16,x
  lda.w $0020+H*64+P*16,x
  and tmp
  sta.w $0020+H*64+P*16,x
.ENDR
.ENDR
  plx
  inx
  inx
  cpx #16
  bne @line
  plb
  rtl
.ENDS
