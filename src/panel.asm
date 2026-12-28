; The text panel of the houses. The original's is 20 cells wide beside a portrait of 16; we have 32 cells for both. So the panel is
; 17 cells and its text proportional, on BG3: PBUF holds 16x16 tiles (2 bits per dot, colour 3 = white), drawn letter by letter.
; The original goes on counting 18 letters per line; PPOS remembers at which dot each of its columns begins.
; Called with JSL: 8-bit registers, direct page 0, data bank $7E.
.DEFINE PBUF    $7F5000
.DEFINE PPOS    $7F6000         ; per row 20 columns: dot
.DEFINE PX0     $7F6180         ; per row of tiles: first and last changed column, 255 = none
.DEFINE PX1     $7F6190
.DEFINE PMAP    $7F6200         ; the map of BG3
.DEFINE STREAMB $7F6600         ; the map of a portrait: 256 words
.DEFINE PANY    $0563           ; 1 = tiles changed, 2 = the map too
.DEFINE STREAMP $0564
.DEFINE NBX     $0566           ; a small window over a house: its first column and first row
.DEFINE NBY     $0567
.DEFINE NBW     $05D8           ; its size; 0 = none
.DEFINE NBH     $05D9
.DEFINE GPEN    $05DA
.DEFINE GROW    $05DB
.DEFINE GPOS    $05DC           ; place in PPOS
.DEFINE GDST    $05DE
.DEFINE GBITS   $0878           ; (behind SPALP)
.DEFINE GBLANK  $087C           ; the column after the last blank
.DEFINE LETTERS $C0D100         ; 96 letters of 16 lines
.DEFINE LWIDTH  $C0D700         ; their first dot and width
.DEFINE ARROWB  $C0D7C0         ; the arrow of the menus, 8 lines
.DEFINE PANELX  124             ; screen place of the text
.DEFINE PROWS   14

.BASE $A0
.BANK 5 SLOT 0
.ORG $3000
.SECTION "panel" FORCE
.ACCU 8
.INDEX 8
; --- GROW, column A -> 16-bit X = place in PPOS (also GPOS), GPEN = the dot where it begins
PanelPen:
  pha
  lda.w GROW
  asl a
  asl a
  adc.w GROW
  asl a
  asl a                         ; * 20: up to 260
  sta.w GPOS
  lda.w GROW
  cmp #13
  lda #0
  rol a
  sta.w GPOS+1
  pla
  pha
  rep #$30
  .ACCU 16
  .INDEX 16
  and #$00FF
  clc
  adc.w GPOS
  sta.w GPOS
  tax
  sep #$20
  .ACCU 8
  pla
  beq @have                     ; the first column begins at 0
  sta.w GPEN                    ; (the column)
  lda.l PPOS,x
  bne @have
  lda #0                        ; blanks before it (the original only moves its cursor): 4 dots each
  sta.w GBITS
- lda.w GBITS
  clc
  adc #4
  sta.w GBITS
  dex
  dec.w GPEN
  beq @indent
  lda.l PPOS,x
  beq -
  clc
  adc.w GBITS
  bra @have
@indent:                        ; or an indent: 6
  lda.w GBITS
  lsr a
  clc
  adc.w GBITS
@have:
  sta.w GPEN
  rts
  .INDEX 8
PanelDirty:                     ; tile columns A and the next, tile row GROW
  phx
  sta.w GBITS
  ldx.w GROW
  cmp.l PX0,x
  bcs +
  sta.l PX0,x
+ inc a
  cmp #16
  bcc +
  lda #15
+ cmp.l PX1,x
  bcc +
  sta.l PX1,x
+ lda #1
  tsb.w PANY
  lda.w GBITS
  plx
  rts
PanelDest:                      ; -> GDST = place in PBUF of row GROW, dot GPEN
  lda.w GPEN
  and #$F8
  sta.w GDST
  stz.w GDST+1
  rep #$20
  .ACCU 16
  asl.w GDST                    ; column * 16
  lda.w GROW
  and #$00FF
  xba                           ; row * 256
  clc
  adc.w GDST
  sta.w GDST
  sep #$20
  .ACCU 8
  rts

PanelGlyph:                     ; $F8 = letter at cursor $48, $49
  lda.b $49
  cmp #PROWS-1
  bcc +
  rtl
+ sta.w GROW
  lda.b $48
  lsr a
  jsr PanelPen
  .INDEX 16
  lda.b $F8
  sec
  sbc #$20
  cmp #96
  bcc +
  lda #0
+ rep #$20
  .ACCU 16
  and #$00FF
  pha
  asl a
  tax
  sep #$20
  .ACCU 8
  lda.l LWIDTH+1,x
  beq @space
  inc a
  bra +
@space:
  lda #4
+ phx
  ldx.w GPOS
  clc
  adc.w GPEN
  sta.l PPOS+1,x
  plx
  cmp #130                      ; one or two dots too far to the right? then closer to the letter before it
  bcc +
  sbc #129
  sta.w GBITS
  lda.w GPEN
  sec
  sbc.w GBITS
  sta.w GPEN
+ lda.l LWIDTH+1,x
  bne +
  plx                           ; nothing to draw
  sep #$10
  rtl
+ lda.l LWIDTH,x                ; dots to the left of the letter: gone
  sta.w GBITS+2
  lda.w GPEN
  and #7
  sta.w GBITS+3
  jsr PanelDest
  rep #$20
  .ACCU 16
  pla
  asl a
  asl a
  asl a
  asl a
  tax                           ; the letter's lines
  sep #$20
  .ACCU 8
  ldy.w #16
@line:
  lda.l LETTERS,x
  beq @next
  phx
  phy
  ldy.w #0
  sep #$10
  .INDEX 8
  ldx.w GBITS+2
  beq +
- asl a
  dex
  bne -
+ stz.w GBITS                   ; to dot GPEN: GBITS+1 = left tile, GBITS = right tile
  ldx.w GBITS+3
  beq +
- lsr a
  ror.w GBITS
  dex
  bne -
+ sta.w GBITS+1
  rep #$10
  .INDEX 16
  ldx.w GDST
  ora.l PBUF,x
  sta.l PBUF,x
  sta.l PBUF+1,x
  lda.w GBITS
  beq +
  ora.l PBUF+16,x
  sta.l PBUF+16,x
  sta.l PBUF+17,x
+ ply
  plx
@next:
  inx
  rep #$20
  .ACCU 16
  inc.w GDST
  inc.w GDST
  dey
  tya
  cmp.w #8                      ; the lower half: next row of tiles
  bne +
  lda.w GDST
  clc
  adc.w #256-16
  sta.w GDST
+ sep #$20
  .ACCU 8
  cpy.w #0
  bne @line
  sep #$10
  .INDEX 8
PanelMark:
  lda.w GPEN
  lsr a
  lsr a
  lsr a
  jsr PanelDirty
  inc.w GROW
  jsr PanelDirty
  rtl

PanelChar8:                     ; the 8x8 signs: A = letter; the arrow of the menus or a blank
  pha
  lda.b $49
  cmp #PROWS
  bcc +
  pla
  rtl
+ sta.w GROW
  lda.b $48
  lsr a
  jsr PanelPen
  .INDEX 16
  ldx.w GPOS
  lda.l PPOS+1,x                ; the next column has its place already
  bne @known
  lda 1,s
  cmp #$21
  beq @wide                     ; the arrow
  lda.w GPEN                    ; an indent, or several blanks: 7 dots each, there the arrow may come
  beq @wide
  cpx.w GBLANK
  beq @wide
  lda.b $48                     ; a space between words: 6 dots, or 5 or 4 where the line is full; 7 dots are kept
  lsr a                         ; for every column to come: 7 * column + 9 - place (port/widths.py tries it on all texts)
  sta.w GBITS
  asl a
  asl a
  asl a
  sec
  sbc.w GBITS
  clc
  adc #9
  sec
  sbc.w GPEN
  bcc @narrow
  cmp #7
  bcc ++
  lda #6
++ cmp #4
  bcs +
@narrow:
  lda #4
  bra +
@wide:
  lda #7
+ clc
  adc.w GPEN
  sta.l PPOS+1,x
@known:
  sec
  sbc.w GPEN                    ; its width: that much is wiped
  cmp #8
  bcc +
  lda #8
+ sta.w GBITS
  inx
  stx.w GBLANK
  sep #$10
  .INDEX 8
  lda #0
- sec
  ror a
  dec.w GBITS
  bne -
  pha
  jsr PanelDest
  pla
  sta.w GBITS+1
  stz.w GBITS
  rep #$20
  .ACCU 16
  lda.w GPEN
  and.w #7
  beq +
  tay
- lsr.w GBITS
  dey
  bne -
+ sep #$20
  .ACCU 8
  ldy #0
@line:
  lda #0
  cpy #7
  bcs +
  lda 1,s
  cmp #$21
  bne ++
  phx
  tyx
  lda.l ARROWB,x
  plx
  bra +
++ lda #0
+ sta.w GBITS+2
  stz.w GBITS+3
  phx
  lda.w GPEN
  and #7
  tax
  beq +
- lsr.w GBITS+2
  ror.w GBITS+3
  dex
  bne -
+ rep #$10
  .INDEX 16
  ldx.w GDST
  lda.w GBITS+1
  eor #$FF
  and.l PBUF,x
  ora.w GBITS+2
  sta.l PBUF,x
  sta.l PBUF+1,x
  lda.w GBITS
  beq +
  eor #$FF
  and.l PBUF+16,x
  ora.w GBITS+3
  sta.l PBUF+16,x
  sta.l PBUF+17,x
+ inx
  inx
  stx.w GDST
  sep #$10
  .INDEX 8
  plx
  iny
  cpy #8
  bne @line
  pla
  lda.w GPEN
  lsr a
  lsr a
  lsr a
  jsr PanelDirty
  rtl

PanelOn:                        ; carry: the text goes to the panel (a house, and no other window over it)
  lda.w DPAGE+house
  beq @no
  lda.b $3E
  cmp #1
  bne @no
  sec
  rts
@no:
  clc
  rts
PanelClear:
  jsr PanelOn
  bcs PanelWipe
  rtl
PanelWipe:                      ; no text at all
  phy
  phx
  rep #$30
  .ACCU 16
  .INDEX 16
  lda #0
  sta.l PBUF
  phb
  ldx #PBUF&$FFFF
  ldy #(PBUF&$FFFF)+1
  lda #PPOS-PBUF+319            ; and the columns' places behind it
  .db $54, $7F, $7F
  plb
  lda #$0000
  ldx #14
- sta.l PX0,x
  dex
  dex
  bpl -
  lda #$0F0F
  ldx #14
- sta.l PX1,x
  dex
  dex
  bpl -
  sep #$30
  .ACCU 8
  .INDEX 8
  lda #1
  tsb.w PANY
  lda #$FF
  sta.w GBLANK
  sta.w GBLANK+1
  plx
  ply
  rtl
PanelScroll:                    ; the text moves up by one row of tiles
  jsr PanelOn
  bcs +
  rtl
+ rep #$30
  .ACCU 16
  .INDEX 16
  phb
  ldx #(PBUF&$FFFF)+256
  ldy #PBUF&$FFFF
  lda #PROWS*256-257
  .db $54, $7F, $7F
  ldx #(PPOS&$FFFF)+20
  ldy #PPOS&$FFFF
  lda #PROWS*20-21
  .db $54, $7F, $7F
  plb
  ldx #254
  lda #0
- sta.l PBUF+PROWS*256-256,x
  dex
  dex
  bpl -
  ldx #14
- lda #$0000
  sta.l PX0,x
  lda #$0F0F
  sta.l PX1,x
  dex
  dex
  bpl -
  sep #$30
  .ACCU 8
  .INDEX 8
  lda #1
  tsb.w PANY
  rtl

; --- a small window over the house: $3F-$42, or none
PanelBox:
  lda.w DPAGE+house
  beq @end
  lda.b $3E                     ; (the panel itself)
  beq @end
  lda.b $3F
  sta.w NBX
  lda.b $40
  sta.w NBY
  lda.b $41
  sta.w NBW
  lda.b $42
  sta.w NBH
  lda #2
  tsb.w PANY
@end:
  rts
PanelNoBox:
  lda.w DPAGE+house
  beq @end
  stz.w NBW
  stz.w NBH
  lda #2
  tsb.w PANY
@end:
  rts

; --- the map of a portrait, as the original unpacks it: A:X = address in the file
StreamStart:
  phy
  phx
  sta.w GBITS+1
  stx.w GBITS
  rep #$30
  .ACCU 16
  .INDEX 16
  stz.w STREAMP
  lda.w PACKFILE
  and #$00FF
  asl a
  asl a
  tax
  lda.l FILES+2,x
  tax
- lda.l $C00000,x
  cmp #$FFFF
  beq @end                      ; (not a portrait)
  cmp.w GBITS
  bne @next
  lda.l $C00009,x
  and #$00FF
  cmp #2
  beq @found
@next:
  txa
  clc
  adc #10
  tax
  bra -
@found:
  lda.l $C00006,x
  sta.w DPAGE+mptr
  lda.l $C00008,x
  sta.w DPAGE+mptr+2
  phd
  lda #DPAGE
  tcd
  ldy #510
- lda [mptr],y
  tyx
  sta.l STREAMB,x
  dey
  dey
  bpl -
  pld
@end:
  sep #$30
  .ACCU 8
  .INDEX 8
  plx
  ply
  rtl
StreamByte:                     ; -> A; keeps X and Y
  phx
  rep #$10
  .INDEX 16
  ldx.w STREAMP
  lda.l STREAMB,x
  inx
  stx.w STREAMP
  sep #$10
  .INDEX 8
  plx
  rtl
.ENDS
