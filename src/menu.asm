; The icons of the menus (equipment, inventory, things he finds) and saved games. Called with JSL from the translated logic:
; 8-bit registers, direct page 0, data bank $7E.
; The original draws an icon as 2x2 cells of its map with colour sets of their own; here icons are sprites in front of the window
; (Icons in ys.asm), with two of the eight sprite colour sets while a window with icons is open.
.DEFINE ICN     $0541           ; how many icons
.DEFINE FITDX   $0542           ; how far WinFit moved the last window (columns, signed)
.DEFINE ICONS   $7F6800         ; 4 bytes each: column, row (cells from the camera), picture + 64 * colour set, level of its window
.DEFINE ICMAX   40
.DEFINE ICCELL  64              ; their numbers among the original's 512 sprite cells: 64-127 are letters there, never sprites
.DEFINE SRAM    $700000         ; saved games: 64 bytes each; 0 = made by itself at every scene entrance, 1-95 = the player's
.DEFINE SAVLEN  45
.DEFINE PREVQ   $0557           ; 5 = the file under the arrow exists
.DEFINE SVSUM   $0555

.BASE $A0
.BANK 5 SLOT 0
.ORG $3800
.SECTION "menu" FORCE
.ACCU 8
.INDEX 8
DrawIcon:                       ; A = number of the icon; cursor $48 (half cells), $49 in the window whose inside begins at $46, $47
  cmp #THINGS
  bcc +
  jsl Trap
+ phx
  phy
  tax
  lda.l IMG82+ICONTAB,x          ; the original's table: colour set * 64 + picture
  pha
  lda.w ICN
  cmp #ICMAX
  bcs @full
  asl a
  asl a
  tax
  lda.b $48
  lsr a
  clc
  adc.b $46
  sta.l ICONS,x
  lda.b $49
  clc
  adc.b $47
  sta.l ICONS+1,x
  pla
  sta.l ICONS+2,x
  lda.b $3E
  sta.l ICONS+3,x
  inc.w ICN
  bra @end
@full:
  pla
@end:
  lda.b $48
  clc
  adc #4
  sta.b $48
  ply
  plx
  rtl

IconsClose:                     ; a window was closed, $3E are left: its icons go
  phx
- lda.w ICN
  beq @end
  dec a
  asl a
  asl a
  tax
  lda.l ICONS+3,x
  cmp.b $3E
  beq @end
  bcc @end
  dec.w ICN
  bne -
  jsr FreeSets
@end:
  plx
  rts
FreeSets:                       ; all sprite colour sets are free: every actor on screen takes its own again in the next picture
  ldx #23
  lda #$FF
- sta.w SPALOF,x
  dex
  bpl -
  rts

IconPictures:                   ; from PutPictures, 16-bit registers: the pictures at PACKPTR are icons
  .ACCU 16
  .INDEX 16
  sep #$30
  .ACCU 8
  .INDEX 8
  jsr FreeSets
  lda #$1A                      ; the original's map colours 10 and 11
  sta.w SPALP
  inc a
  sta.w SPALP+1
.IF BOOK == 2
  inc a                         ; Ys II has four
  sta.w SPALP+2
  inc a
  sta.w SPALP+3
  lda #1                        ; the figures may use the others until icons come that need them (IconSets)
  sta.l $7F7C92
.ENDIF
  ldx #ICCELL                   ; the ones of another menu are not valid any more
- lda.w SLOTOF,x
  cmp #$FF
  beq +
  asl a
  tay
  lda #$FF
  sta.w KEY,y
  sta.w KEY+1,y
  sta.w SLOTOF,x
  stz.w PKOK                    ; (a large portrait is drawn anew)
+ inx
  bpl -
  rep #$30
  rts

; --- saved games. Slot = $30E2 + $30E3 + 1; the original keeps files of 45 bytes on the console's backup memory
.ACCU 8
.INDEX 8
SaveSlot:                       ; -> X = place in SRAM, 16-bit registers
  lda.w $30E2
  clc
  adc.w $30E3
  inc a
SaveAt:
  rep #$30
  .ACCU 16
  .INDEX 16
  and #$007F
  xba
  lsr a
  lsr a
  tax
  rts
SaveSum:                        ; sum of the 45 bytes at SRAM+X -> A; keeps X
  phx
  lda #$5953
  sta.w SVSUM
  ldy #SAVLEN
- lda.l SRAM,x
  and #$00FF
  clc
  adc.w SVSUM
  xba                           ; (the order counts too)
  sta.w SVSUM
  inx
  dey
  bne -
  plx
  lda.w SVSUM
  rts
.ACCU 8
.INDEX 8
SaveCheck:                      ; from ys.asm, 8-bit A, 16-bit X and Y: A = 1 if file 0 is there
  phb
  php
  sep #$30
  lda #$7E
  pha
  plb
  lda #0
  jsr SaveAt
  .ACCU 16
  .INDEX 16
  jsr SaveSum
  ldy #0
  cmp.l SRAM+SAVLEN+1,x
  bne +
  eor #$FFFF
  cmp.l SRAM+SAVLEN+3,x
  bne +
  iny
+ tya
  plp
  .ACCU 8
  plb
  ora #0
  rtl
.INDEX 8
ReadAuto:                       ; file 0, at the start of the program
  phx
  phy
  lda #0
  jsr SaveAt
  bra SaveRead
ReadSave:                       ; file -> $3088; A = 0: there is one
  phx
  phy
  jsr SaveSlot
SaveRead:
  .ACCU 16
  .INDEX 16
  jsr SaveSum
  cmp.l SRAM+SAVLEN+1,x
  bne @none
  eor #$FFFF
  cmp.l SRAM+SAVLEN+3,x
  bne @none
  ldy #0
  sep #$20
  .ACCU 8
- lda.l SRAM,x
  sta.w $3088,y
  inx
  iny
  cpy #SAVLEN
  bne -
  sep #$30
  .INDEX 8
  lda #0
  bra @end
@none:
  sep #$30
  lda #1
@end:
  ply
  plx
  ora #0
  rtl
WriteSave:                      ; $30B5 -> file; A = 0: done
  jsl WriteAuto                 ; (what CONTINUE goes back to)
  phx
  phy
  jsr SaveSlot
  bra SaveWrite
WriteAuto:                      ; $30B5 -> file 0
  phx
  phy
  lda #0
  jsr SaveAt
SaveWrite:
  .ACCU 16
  .INDEX 16
  phx
  ldy #0
  sep #$20
  .ACCU 8
- lda.w $30B5,y
  sta.l SRAM,x
  inx
  iny
  cpy #SAVLEN
  bne -
  rep #$20
  .ACCU 16
  plx
  jsr SaveSum
  sta.l SRAM+SAVLEN+1,x
  eor #$FFFF
  sta.l SRAM+SAVLEN+3,x
  sep #$30
  .ACCU 8
  .INDEX 8
  ply
  plx
  lda #0
  rtl
.ENDS
