; Windows and text. The original writes both into its video map; here the part it writes is kept in RAM as the original's
; own map words (WMAP, by cell from the camera; 0 = the map of the scene shows), and WinShow in ys.asm brings what changed to ours.
; Called with JSL from the translated logic: 8-bit registers, direct page 0, data bank $7E.
.DEFINE WMAP    $7F2000         ; 17 rows of 64 words
.DEFINE WSAVE   $7F2900         ; what lies below an open window: 5 levels of $500 bytes
.DEFINE WX0     $0530           ; per row: first and last changed column; WX0 = 255: nothing
.DEFINE WX1     $0544
.DEFINE WROWS   17
.DEFINE WANY    $0558           ; 1 = something changed
.DEFINE WCNT    $0559
.DEFINE WX      $055A
.DEFINE WY      $055B
.DEFINE WSRC    $05CA           ; 1 = the word read last is a tile of the map, WTILE
.DEFINE WTILE   $05CC
.DEFINE WCOL    $05CE           ; WinRead: column of the map, 2 * number of words
.DEFINE WEND    $05D0
.DEFINE WSROW   $05D2
.DEFINE WSTAR   $05D6
.DEFINE SKY     $05D4           ; 1 = the sky of the last fight lies over the map
.DEFINE WWORD   $055C
.DEFINE WPTR    $055E
.DEFINE WSAVP   $0560           ; place in WSAVE
.DEFINE WOPEN   $0562           ; 1 = a window lies on the map
.DEFINE WDMA    $0F00           ; rows on their way to the video memory: address, source, bytes, 0; up to 32
.DEFINE WOUT    $7F4200         ; the same rows as our map words
.DEFINE GLYPHS  $0900           ; our numbers for the 8x16 letters in WMAP: 2 per letter from $20 on

.BASE $A0
.BANK 5 SLOT 0
.ORG $2000
.SECTION "window" FORCE
.ACCU 8
.INDEX 8
; --- columns A .. X of row WY are the map's again: nothing is drawn over them (map.asm). To be drawn anew only if something was, or if one of its tiles has changed (WWORD not 0)
WinMapAgain:
  sta.w WX                      ; the first
  stx.w WCNT                    ; the last column
  lda.w WY
  cmp #WROWS
  bcs @end
  jsr WinIndex
  .ACCU 16
  .INDEX 16
  lda.w WX
  and #$00FF
  sta.w WPTR
  lda.w WCNT
  and #$00FF
  sec
  sbc.w WPTR
  inc a
  tay                           ; so many
- lda.l WMAP,x
  beq +
  lda #0
  sta.l WMAP,x
  inc.w WWORD
+ inx
  inx
  dey
  bne -
  sep #$30
  .ACCU 8
  .INDEX 8
  lda.w WWORD
  beq @end
  ldx.w WCNT
  lda.w WX
  jsr WinDirty
@end:
  rts
; --- a map address of the original in $2DC0,$2DC1 -> WX, WY = cell from the camera
WinPlace:
  lda.w $2C38
  lsr a
  lda.w $2C37
  ror a
  lsr a
  lsr a
  sta.w WX                      ; scroll in cells
  lda.w $2DC0
  sec
  sbc.w WX
  and #$3F
  sta.w WX
  lda.w $2C3A
  lsr a
  lda.w $2C39
  ror a
  lsr a
  lsr a
  sta.w WY
  lda.w $2DC0
  asl a
  lda.w $2DC1
  rol a
  sta.w WWORD
  lda.w $2DC0
  asl a
  asl a
  rol.w WWORD
  lda.w WWORD
  sec
  sbc.w WY
  and #$1F
  sta.w WY
  rts
; --- WX, WY -> 16-bit X = place in WMAP, 16-bit registers
WinIndex:
  rep #$30
  .ACCU 16
  .INDEX 16
  lda.w WY
  and #$00FF
  xba
  lsr a
  sta.w WPTR
  lda.w WX
  and #$00FF
  asl a
  ora.w WPTR
  tax
  rts
  .ACCU 8
  .INDEX 8
; --- columns A .. X of row WY have changed
WinDirty:
  phy
  ldy.w WY
  cpy #WROWS
  bcs @end
  cmp.w WX0,y
  bcs +
  sta.w WX0,y
+ lda.w WX0,y                   ; (a fresh row: WX1 is only valid with WX0)
  txa
  cmp.w WX1,y
  bcc +
  sta.w WX1,y
+ lda #1
  sta.w WANY
@end:
  ply
  rts

WinLineBuf:                     ; A words from $2DC5
  ldx #$C5
  stx.b $6B
  ldx #$2D
  stx.b $6C
WinLine:                        ; A words from ($6B) to the map address in $2DC0
  sta.w WCNT
  jsr WinPlace
  lda.w WY
  cmp #WROWS
  bcs @end
  lda.w WX
  clc
  adc.w WCNT
  dec a
  cmp #64
  bcs @end                      ; (left of the camera: never seen)
  jsr WinIndex
  .ACCU 16
  .INDEX 16
  lda.w WCNT
  and #$00FF
  asl a
  sta.w WEND
  lda #$FFFF                    ; no word has changed yet
  sta.w WCOL
  ldy #0
- lda ($6B),y
  cmp.l WMAP,x
  beq +
  sta.l WMAP,x
  sty.w WTILE                   ; the last one that did
  lda.w WCOL
  bpl +
  sty.w WCOL                    ; the first
+ iny
  iny
  inx
  inx
  cpy.w WEND
  bne -
  lda.w WCOL
  bmi @same
  lsr.w WTILE
  lsr.w WCOL
@same:
  sep #$30
  .ACCU 8
  .INDEX 8
  lda.w WCOL+1
  bmi @end
  lda.w WX
  clc
  adc.w WTILE
  tax
  lda.w WX
  clc
  adc.w WCOL
  jsr WinDirty
@end:
  rtl

SkyRow:                         ; 1C:6F34: 36 cells from column X of row Y (from the camera) become sky, tiles from ($10), unless they belong to the floor (colour set 1).
  lda.l SKYHOLD                 ; Four rows in every pass: only the cells that change are drawn
  beq +
  rtl
+ stx.w WX
  sty.w WY
  lda #$C5
  sta.b $6B
  lda #$2D
  sta.b $6C
  jsr WinIndex
  .ACCU 16
  .INDEX 16
  lda #1
  sta.w SKY
  txa
  clc
  adc #72
  sta.w WEND
  lda.w WY                      ; the row's place in the map memory
  and #$00FF
  clc
  adc.b $65
  pha
  and #$001F
  xba
  lsr a
  lsr a
  lsr a
  sta.w WSROW
  pla
  and #$0020
  xba
  lsr a
  lsr a
  tsb.w WSROW
  lda.b $10
  tay
  and #$E000
  cmp #$6000
  bne +
  tya                           ; the area's own page 3 lies at $E000
  clc
  adc #$8000
  tay
+ 
                                ; four cells at a time; nearly always they are what they were: sky with its star, or floor (colour set 1)
  lda.b $5F
  clc
  adc #$3000
  sta.w WSTAR
@four:
.REPEAT 4 INDEX I
  lda.l WMAP+I*2,x
  cmp #$2000
  bcc +
  lda.w I,y
  and #$00FF
  clc
  adc.w WSTAR
  cmp.l WMAP+I*2,x
  beq ++
  bra +++
+ cmp #$1000
  bcs ++
+++
  phx
  phy
  txa
  clc
  adc #I*2
  tax
  tya
  clc
  adc #I
  tay
  jsr @cell
  ply
  plx
++
.ENDR
  txa
  clc
  adc #8
  tax
  tya
  clc
  adc #4
  tay
  cpx.w WEND
  beq @over
  jmp @four
@over:
  sep #$30
  .ACCU 8
  .INDEX 8
  rtl
  .ACCU 16
  .INDEX 16
@cell:                          ; one cell that changes, or that nobody has looked at yet
  lda.l WMAP,x
  beq @map
  and #$F000
  cmp #$1000
  beq @next
@star:
  lda.w $0000,y
  and #$00FF
  clc
  adc.b $5F
  adc #$3000
  cmp.l WMAP,x
  bne @draw
@next:
  rts
@map:                           ; nothing is drawn there: the tile of the map
  phx
  phy
  jsr @column
  pha
  lda.w WY
  and #$00FF
  clc
  adc.b $65
  tay
  pla
  jsr MapCellAt
  .ACCU 16
  and #$00FF
  sta.w WTILE
  tay
  lda ($50),y
  and #$00FF
  xba
  ora.w WTILE
  ply
  plx
  pha
  and #$F000
  cmp #$1000
  beq +
  pla
  bra @star
+ pla                           ; the floor: noted, the picture is right already
  clc
  adc.b $5F
  sta.l WMAP,x
  bra @next
@draw:
  sta.l WMAP,x
  phx
  lda.w DPAGE+qlen
  cmp #40*4                     ; (more would take too long in one vertical blank)
  bcs @full
  jsr @column
  pha
  and #$0020
  beq +
  lda #$0400
+ ora.w WSROW
  sta.w WTILE
  pla
  and #$001F
  ora.w WTILE
  ldx.w DPAGE+qlen
  sta.l QUEUE,x
  lda.w $0000,y
  and #$00FF
  ora #$0C00
  sta.l QUEUE+2,x
  inx
  inx
  inx
  inx
  stx.w DPAGE+qlen
  plx
  jmp @next
@full:                          ; (all of it is new: when the sky appears) the way of the windows
  phy
  txa
  and #$007F
  lsr a
  sep #$30
  .ACCU 8
  .INDEX 8
  tax
  jsr WinDirty
  rep #$30
  .ACCU 16
  .INDEX 16
  ply
  plx
  jmp @next
@column:                        ; X = place in WMAP -> A = column of the map
  txa
  and #$007F
  lsr a
  clc
  adc.b $63
  rts
  .ACCU 8
  .INDEX 8

WinReadBuf:                     ; the other way: A words of the map at $2DC0 to $2DC5
  ldx #$C5
  stx.b $6B
  ldx #$2D
  stx.b $6C
WinRead:
  sta.w WCNT
  jsr WinPlace
  lda.w DPAGE+house             ; the usual case: a part of one row that we keep, wholly inside a map that is no ring (the sky of the last fight: four rows in every pass)
  bne @slow
  lda.w WY
  cmp #WROWS
  bcs @slow
  rep #$30
  .ACCU 16
  .INDEX 16
  lda.w DPAGE+ring
  bne @slow16
  lda.w WY
  and #$00FF
  clc
  adc.b $65
  cmp.w DPAGE+maph
  bcs @slow16
  asl a
  tax
  lda.w ROWLO,x
  sta.w DPAGE+mptr
  lda.w ROWBK,x
  sta.w DPAGE+mptr+2
  lda.w WCNT
  and #$00FF
  sta.w WEND
  lda.w WX
  and #$00FF
  clc
  adc.w WEND
  cmp #49                       ; beyond the 48 columns that we keep
  bcs @long
  lda.w WX
  and #$00FF
  clc
  adc.b $63
  bmi @long
  sta.w WCOL
  clc
  adc.w WEND
  cmp.w DPAGE+mapw
  bcc @fast
  beq @fast
  jmp @long
@slow16:
  sep #$30
  .ACCU 8
  .INDEX 8
@slow:
  ldy #0
  jmp @next
  .ACCU 16
  .INDEX 16
@fast:
  jsr WinIndex
  lda.w WCNT
  and #$00FF
  asl a
  sta.w WEND
  ldy #0                        ; what is drawn there
- lda.l WMAP,x
  sta ($6B),y
  inx
  inx
  iny
  iny
  cpy.w WEND
  bne -
- dey                           ; and where nothing is: the tile of the map, with its colour set
  dey
  bmi @done
  lda ($6B),y
  bne -
  phy
  tya
  lsr a
  clc
  adc.w WCOL
  tay
  phd
  lda #DPAGE
  tcd
  lda [mptr],y
  pld
  and #$00FF
  sta.w WTILE
  tay
  lda ($50),y
  and #$00FF
  xba
  ora.w WTILE
  clc
  adc.b $5F
  ply
  sta ($6B),y
  bra -
@done:
  sep #$30
  .ACCU 8
  .INDEX 8
  rtl
  .ACCU 16
  .INDEX 16
; the same for a row that goes on beyond what we keep, or beyond the map (the first boss of Ys I looks at two rows of 45 cells in every step): what WinWord finds, cell by cell. The original's video map has 64
; columns: 48 to 63 lie left of the camera, and what comes after 63 is taken for 64 columns further left, as there
@long:
  jsr WinIndex                  ; (WPTR and WWORD are free after it)
  asl.w WEND
  lda.w WX
  and #$00FF
  sta.w WCOL
  lda #48
  sec
  sbc.w WCOL
  bcs +
  lda #0
+ asl a
  cmp.w WEND
  bcc +
  lda.w WEND
+ sta.w WPTR                    ; so many bytes of the row are kept
  ldy #0
  bra +
- lda.l WMAP,x
  sta ($6B),y
  inx
  inx
  iny
  iny
+ cpy.w WPTR
  bne -
  lda #0
  bra +
- sta ($6B),y
  iny
  iny
+ cpy.w WEND
  bne -
  lda.w WCOL                    ; the column of the map that the first word shows, for each of the three parts; from the last to the first
  clc
  adc.b $63
  pha
  sec
  sbc #128
  tax
  lda #64
  sec
  sbc.w WCOL
  asl a
  jsr @part
  lda 1,s
  sec
  sbc #64
  tax
  lda.w WPTR
  jsr @part
  plx
  lda #0
  jsr @part
  jmp @done
@part:                          ; words from byte A up to Y, X = column for byte 0: where nothing is drawn, the tile of the map with its colour set. Y ends at A
  sta.w WWORD
  stx.w WCOL
- cpy.w WWORD
  beq @have
  bcc @have
  dey
  dey
  lda ($6B),y
  bne -
  phy
  tya
  lsr a
  clc
  adc.w WCOL
  cmp.w DPAGE+mapw
  bcs @outside
  tay
  phd
  lda #DPAGE
  tcd
  lda [mptr],y
  pld
  bra +
@outside:
  lda.w $2C5B
+ and #$00FF
  sta.w WTILE
  tay
  lda ($50),y
  and #$00FF
  xba
  ora.w WTILE
  clc
  adc.b $5F
  ply
  sta ($6B),y
  bra -
@have:
  rts
  .ACCU 8
  .INDEX 8
@next:
  phy
  stz.w WSRC
  jsr WinWord
  ldy.w WSRC                    ; a tile of the map: with its colour set (the last fight tells the floor from the sky by it)
  beq +
  ldy.w DPAGE+house
  bne +
  ldy.w WTILE
  xba
  clc
  adc ($50),y
  xba
+ ply
  sta ($6B),y
  iny
  xba
  sta ($6B),y
  iny
  inc.w WX
  dec.w WCNT
  bne @next
  rtl
WinWord:                        ; B:A = the word at WX, WY: of a window, or the scene's tile as the original numbers it
  lda.w WX
  cmp #48
  bcs @map
  lda.w WY
  cmp #WROWS
  bcs @map
  jsr WinIndex
  .ACCU 16
  .INDEX 16
  lda.l WMAP,x
  sep #$30
  .ACCU 8
  .INDEX 8
  xba
  beq +
  xba
  rts
+ xba
  bne @have
@map:
  lda.w WX
  cmp #48
  bcc +
  ora #$C0
+ rep #$30
  .ACCU 16
  .INDEX 16
  and #$00FF
  cmp #$0080
  bcc +
  ora #$FF00
+ clc
  adc.b $63
  pha
  lda.w WY
  and #$00FF
  cmp #$0018
  bcc +
  ora #$FFE0
+ clc
  adc.b $65
  tay
  pla
  jsr MapCellAt
  .ACCU 16
  and #$00FF
  sta.w WTILE
  clc
  adc.b $5F
  sep #$30
  .ACCU 8
  .INDEX 8
  inc.w WSRC
  xba
  xba
@have:
  rts

; --- save what a new window will cover, and put it back. Box: $3F,$40 place, $41,$42 size; level $3E
WinLevel:                       ; -> WSAVP = place of this level in WSAVE
  rep #$20
  .ACCU 16
  lda.b $3E
  and #$0007
  xba
  sta.w WSAVP
  asl a
  asl a
  adc.w WSAVP
  sta.w WSAVP
  sep #$20
  .ACCU 8
  rts
WinSave:
  lda #1
  sta.w WOPEN
  jsr PanelBox
  jsr WinLevel
  ldy #0
@row:
  jsr WinRowOf
  .ACCU 16
  .INDEX 16
- lda.l WMAP,x
  phx
  ldx.w WSAVP
  sta.l WSAVE,x
  inx
  inx
  stx.w WSAVP
  plx
  inx
  inx
  dec.w WWORD
  bne -
  sep #$30
  .ACCU 8
  .INDEX 8
  iny
  cpy.b $42
  bne @row
  rtl
WinRestore:
  lda.b $3E
  ora.w DPAGE+house             ; (a house is like a window: what lies there is in WMAP)
  sta.w WOPEN
  jsr PanelNoBox
  jsr IconsClose
  jsr WinLevel
  ldy #0
@row:
  jsr WinRowOf
  .ACCU 16
  .INDEX 16
- phx
  ldx.w WSAVP
  lda.l WSAVE,x
  inx
  inx
  stx.w WSAVP
  plx
  sta.l WMAP,x
  inx
  inx
  dec.w WWORD
  bne -
  sep #$30
  .ACCU 8
  .INDEX 8
  lda.b $3F
  clc
  adc.b $41
  dec a
  tax
  lda.b $3F
  jsr WinDirty
  iny
  cpy.b $42
  bne @row
  rtl
WinRowOf:                       ; row Y of the box -> X = place in WMAP, WWORD = its words; 16-bit registers
  tya
  clc
  adc.b $40
  sta.w WY
  lda.b $3F
  sta.w WX
  lda.b $41
  sta.w WWORD
  stz.w WWORD+1
  jmp WinIndex

WinFit:                         ; a window has to lie in the 32 columns we show: moves its box if needed
  stz.w FITDX
  lda.w DPAGE+nofit             ; (TEST: the original's place)
  beq +
@stay:
  rtl
+ lda.w DPAGE+house
  beq @field
  lda.b $3E                     ; a house: its own panel stays (HouseShow); a window over it may reach column 33, so that the people's
  beq @stay                     ; covers lie where the window is
  lda #34
  sec
  sbc.b $41
  bcc @stay
  cmp.b $3F
  bcs @stay
  jsr @move
  rtl
@field:
  rep #$20
  .ACCU 16
  lda.w DPAGE+camx
  sec
  sbc.w DPAGE+pcx
  lsr a
  lsr a
  lsr a
  sep #$20
  .ACCU 8
  sta.w WX                      ; first column that we show
  lda.b $41
  cmp #33
  bcs @end                      ; (the whole field)
  lda.w WX
  clc
  adc #32
  sec
  sbc.b $41
  cmp.b $3F
  bcs +
  jsr @move
+ lda.w WX
  cmp.b $3F
  bcc @end
  jsr @move
@end:
  rtl
@move:                          ; to column A
  pha
  sec
  sbc.b $3F
  sta.w FITDX
  pla
  sta.b $3F
  rts

Glyph:                          ; an 8x16 letter: $F8 = code, cursor $48 (half cells), $49; $4A = colours
  lda #$04
  tsb.b $80
  jsr PanelOn
  bcc +
  jmp PanelGlyph
+ 
  lda.b $48
  lsr a
  clc
  adc.b $46
  sta.w WX
  lda.b $49
  clc
  adc.b $47
  sta.w WY
  lda.b $F8
  sec
  sbc #$20
  cmp #96
  bcc +
  lda #0
+ asl a
  sta.w WWORD
  lda #GLYPHS>>8
  adc #0
  ora.b $4A
  sta.w WWORD+1
  jsr PutWord
  inc.w WWORD
  inc.w WY
  jsr PutWord
  rtl
Glyph16:                        ; $F9,$F8 = Shift-JIS code: digits, letters and a few signs exist
  lda.b $F8
  pha
  lda.b $F9
  cmp #$82
  bne @signs
  lda.b $F8
  cmp #$80
  bcs +
  sbc #$1E                      ; (carry clear: 1F) 4F-58: digits, 60-79: capitals
  bra @have
+ sbc #$20                      ; 81-9A: small letters
  bra @have
@signs:
  ldx #0
- lda.l @codes,x
  beq @none
  cmp.b $F8
  beq @sign
  inx
  inx
  bra -
@sign:
  lda.l @codes+1,x
  bra @have
@none:
  lda #$20
@have:
  pha
  jsr PanelOn                   ; (a house has its own letters)
  bcs +
  lda #$20                      ; it is two cells wide: the second one is empty
  sta.b $F8
  inc.b $48
  inc.b $48
  jsl Glyph
  dec.b $48
  dec.b $48
+ pla
  sta.b $F8
  jsl Glyph
  pla
  sta.b $F8
  rtl
@codes:                         ; second byte after $81, sign
  .db $46, $3A, $44, $2E, $43, $2C, $48, $3F, $49, $21, $7C, $2D, 0
GameOver:                       ; the original takes 16x16 letters from the console's own program; here the game's letters, in the middle
  ldx #0
- lda.l @text,x
  beq @end
  sta.b $F8
  txa
  asl a
  clc
  adc #20                       ; (10 letters in 32 cells)
  sta.b $48
  lda #6
  sta.b $49
  phx
  jsl Glyph
  plx
  inx
  bra -
@end:
  rtl
@text:
  .db "GAME  OVER", 0
EndYs1:                         ; he has read the sixth book: the ending of Ys I. (Ys II is not built yet; the tests get black and white letters)
  phx
  ldx #0
  lda #2
  jsl FilmGo
  rep #$30
  .ACCU 16
  .INDEX 16
  lda #0
  ldx #$03FE
- sta.w $3C00,x
  dex
  dex
  bpl -
  lda #$01FF
  sta.w $3C1E                   ; colour 15 of set 0: the letters
  sep #$30
  .ACCU 8
  .INDEX 8
  lda #2
  sta.w $221F
  ldx #0
@line:
  lda.l @lines,x                ; column (half cells), row, text, 0; 255 = end
  cmp #255
  beq @done
  sta.b $48
  inx
  lda.l @lines,x
  sta.b $49
  inx
- lda.l @lines,x
  inx
  cmp #0
  beq @line
  sta.b $F8
  lda.b $48
  pha
  phx
  jsl Glyph
  plx
  pla
  inc a
  inc a
  sta.b $48
  bra -
@done:
  plx
  rtl
@lines:
  .db 18, 3, "The end of Ys I", 0
  .db 10, 6, "The story goes on in", 0
  .db 19, 8, "Ys Book II.", 0
  .db 22, 11, "PRESS START", 0, 255
PutWord:                        ; WWORD at WX, WY
  lda.w WX
  cmp #48
  bcs @end
  tax
  jsr WinDirty
  lda.w WY
  cmp #WROWS
  bcs @end
  jsr WinIndex
  .ACCU 16
  .INDEX 16
  lda.w WWORD
  sta.l WMAP,x
  sep #$30
  .ACCU 8
  .INDEX 8
@end:
  rts
Char8:                          ; an 8x8 letter A at the map address in $2C3E; the status area below the field is ours
  xba
  lda.w $2C3F
  cmp #$08
  bcs @end
  jsr PanelOn
  bcc +
  xba
  jmp PanelChar8
+ lda.w $2C3F
  sta.w $2DC1
  lda.w $2C3E
  sta.w $2DC0
  xba
  sec
  sbc #$20
  cmp #$40
  bcc +
  lda #0
+ tax
  lda.w $668E,x                 ; the original's table of tiles
  clc
  adc.w $307C
  pha
  lda #0
  adc.w $307D
  ora.w $2C40
  pha
  jsr WinPlace
  pla
  sta.w WWORD+1
  pla
  sta.w WWORD
  jsr PutWord
@end:
  rtl

ReadText:                       ; the next byte of a script ($67): page 3 is the bank of the code that runs
  phx
  phy
  lda.b $68
  and #$E0
  cmp #$60
  bne @plain
  lda 5,s                       ; program bank of the caller
  and #7
  cmp #2
  beq @b82
  cmp #6
  beq @b86
@plain:
  lda ($67)
  bra @have
@b86:
  rep #$10
  .INDEX 16
  ldx.b $67
  lda.w $8000,x
  bra @long
@b82:
  rep #$30
  .ACCU 16
  .INDEX 16
  ldx.w #0                      ; a byte that the program changes (the size of a window, a letter)? its copy is in RAM
- lda.l CELLTAB,x
  beq @rom
  cmp.b $67
  beq @cell
  inx
  inx
  inx
  inx
  bra -
@cell:
  lda.l CELLTAB+2,x
  tax
  sep #$20
  .ACCU 8
  lda.w $0000,x
  bra @long
@rom:
  sep #$20
  .ACCU 8
  ldx.b $67
  lda.l IMG82-$6000,x
@long:
  sep #$10
  .INDEX 8
@have:
  inc.b $67
  bne +
  inc.b $68
+ ply
  plx
  ora #0
  rtl

WinClear:                       ; a new scene: no windows (from LoadScene: 16-bit registers, any direct page and bank)
  .ACCU 16
  .INDEX 16
  ldx #WROWS*128-2
  lda #0
- sta.l WMAP,x
  dex
  dex
  bpl -
  ldx #WROWS-1
  sep #$20
  .ACCU 8
  lda #$FF
- sta.l $7E0000+WX0,x
  dex
  bpl -
  lda #0
  ldx #WROWS-1
- sta.l $7E0000+WX1,x
  dex
  bpl -
  sta.l $7E0000+WANY
  sta.l $7E0000+WOPEN
  sta.l $7E0000+ICN
  rep #$20
  .ACCU 16
  rtl
.ENDS
