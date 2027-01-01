; Ys II: rooms that Adol cannot reach from where he stands are dark (docs/YS2.md). The original floods the map window (38 x 16 cells) from his cell; the last cells ($FE and $FF, in some areas more) are walls; what was not reached is
; shown as the cell in $61, $62. Here: UREACH says what is reached (2), USHOWN what the map memory shows; UnseenStep brings the picture to it, four rows in every picture, from the top.
.IF BOOK == 2
.DEFINE UW      38
.DEFINE UH      16
.DEFINE UREACH  $7F4AA6         ; UW * UH bytes: 0 = not (yet) reached, 2 = reached, 1 = outside the map; a row of 1 before it and one behind it, so that nothing goes beyond the window
.DEFINE USHOWN  $7F4D2C         ; a bit per cell of the map memory (64 x 32): it shows the map, not the dark
.DEFINE USTACK  $7F4E2C         ; places to go on from: column, row (a byte each)
.DEFINE USTMAX  466
.DEFINE URL     $4AA6           ; the same three for bank $7F as the data bank
.DEFINE USL     $4D2C
.DEFINE UKL     $4E2C
; UON = $0200 (ys.asm): this scene has such rooms (bit 2 of its mode)
.DEFINE UX      $0202           ; the window's first cell in the map
.DEFINE UY      $0204
.DEFINE UROW    $0206           ; next row to bring up to date; UPASS = passes to go
.DEFINE UPASS   $0208
.DEFINE UTM     $020A
.DEFINE UCNT    $020C
.DEFINE USP     $020E
.DEFINE UDARK   $0210           ; the dark cell's map word
.DEFINE UCOL    $0212
.DEFINE UUP     $0214
.DEFINE UDOWN   $0216
.DEFINE UBIT    $0218
.DEFINE UWALL   $021C           ; (a byte)
; the flood and the comparison have $0200 as their direct page; between them these places are free
.DEFINE UF_C      $0A             ; address of the map's row, of the one above, of the one below
.DEFINE UF_A      $16
.DEFINE UF_B      $19
.DEFINE UF_ROW    $12             ; row * 256
.DEFINE UF_UP     $0D             ; above, below: the cell before was open, too
.DEFINE UF_DOWN   $1D
.DEFINE UF_END    $14             ; first column behind the window or the map
.DEFINE UF_X      $02
.DEFINE UF_L      $06             ; first column that is in the map (UROW, which begins anew after the flood)
.DEFINE UF_SP     $0E
.DEFINE UF_WALL   $1C
.DEFINE UV_N      $0E             ; comparison: cells to go; bit of the cell; its column's lowest bits
.DEFINE UV_BIT    $14
.DEFINE UV_COL     $12
.BASE $80
.BANK 0 SLOT 0
.SECTION "unseen" SEMIFREE
.ACCU 8
.INDEX 8
Unseen:                         ; from the areas and when a scene is shown: 8-bit registers, data bank $7E, direct page 0
  php
  phb
  phd
  rep #$30
  .ACCU 16
  .INDEX 16
  lda #DPAGE
  tcd
  phk
  plb
  jsr UnseenOn
  beq @end
  lda.l $7E0063                 ; the window begins one cell right of the camera
  inc a
  sta.w UX
  lda.l $7E0065
  sta.w UY
  jsr UFlood
  stz.w UROW
  lda #1
  sta.w UPASS
@end:
  pld
  plb
  plp
  rtl
UnseenOn:                       ; -> UON, zero flag; the dark cell
  lda.l $7E0061
  sec
  sbc.l $7E005F
  and #$00FF
  asl a
  tax
  lda.w CELLW,x                 ; (with the colour set as ours has it)
  sta.w UDARK
  lda.l $7E004E
  and #$0004
  sta.w UON
  rts
UnseenNew:                      ; a new scene is made: nothing is reached yet, all is dark (16 bits, direct page ours)
  jsr UnseenOn
  lda #0
  ldx #UW*(UH+2)+254
- sta.l UREACH-UW,x
  dex
  dex
  bpl -
  lda #$0101
  ldx #UW-2
- sta.l UREACH-UW,x
  sta.l UREACH+(UW*UH),x
  dex
  dex
  bpl -
  stz.w UPASS
  rts
UFlood:                         ; what he can reach in the window, from his cell over its four neighbours. The map is read only where the flood comes to
  lda.l $7E2E49                 ; from which cell on it is a wall: every area has its own number in its copy of the routine
  and #$00FF
  ldy #$00FE
  cmp #$0038                    ; the mine
  bne +
  ldy #$007E
+ cmp #$0046                    ; the belfry
  bne +
  ldy #$009E
+ cmp #$0048                    ; the canal, and the way to the core
  beq +
  cmp #$004A
  bne ++
+ ldy #$00FD
++ sty.w UWALL
  lda mapw
  sta.w $0200+UF_END
  lda.w UX
  clc
  adc #UW
  cmp.w $0200+UF_END
  bcs +
  sta.w $0200+UF_END
+ lda.w UX                      ; first column; the original's camera goes a little beyond the map's edges: there is nothing left of 0
  bpl +
  lda #0
+ sta.w $0200+UF_L
  lda maph                      ; rows of the window that lie in the map
  sec
  sbc.w UY
  bpl +
  lda #0
+ cmp #UH
  bcc +
  lda #UH
+ asl a
  tax
  phb
  phd
  pea $7F7F
  plb
  plb
  lda.l URows,x                 ; (17 numbers) they are not reached; those behind them never can be
  pha
  ldx #UW*UH-16
  lda #0
- sta.w URL,x
  sta.w URL+2,x
  sta.w URL+4,x
  sta.w URL+6,x
  sta.w URL+8,x
  sta.w URL+10,x
  sta.w URL+12,x
  sta.w URL+14,x
  txa
  sec
  sbc #16
  tax
  lda #0
  cpx #$8000
  bcc -
  plx
  lda #$0101
- cpx #UW*UH
  bcs +
  sta.w URL,x
  inx
  inx
  bra -
+ lda.l UY                      ; rows above the map
  bpl +
  eor #$FFFF
  inc a
  cmp #UH
  bcc ++
  lda #UH
++ asl a
  tax
  lda.l URows,x
  tax
  lda #$0101
- dex
  dex
  sta.w URL,x
  bne -
+ lda.l $7E003B                 ; his cell in the window, kept inside it as the original does
  jsr USign
  cmp #UH
  bcc +
  lda #UH-1
+ xba
  sta.w UKL
  lda.l $7E003A
  jsr USign
  cmp #UW
  bcc +
  lda #UW-1
+ ora.w UKL
  sta.w UKL
  lda #$0200
  tcd
  ldx #2
  stx.b UF_SP
@pop:
  ldx.b UF_SP
  bne +
  pld
  plb
  rts
+ dex
  dex
  stx.b UF_SP
  lda.w UKL,x
  tay
  and #$FF00
  sta.b UF_ROW
  xba
  asl a
  tax
  tya
  and #$00FF
  tay
  clc
  adc.l URows,x                 ; its place in the window
  pha
  tya
  clc
  adc.b UF_X
  tay                           ; its column in the map
  txa
  plx
  pha
  lda.w URL,x          ; there already, or outside
  and #$00FF
  beq +
  pla
  bra @pop
+ pla
  phx
  clc
  adc.b $04                     ; the map's rows: UY * 2 + row * 2
  clc
  adc.b $04
  tax
  lda.l ROWLO,x
  sta.b UF_C
  lda.l ROWLO+2,x
  sta.b UF_B
  lda.l ROWLO-2,x               ; (of the row above the first one nothing is read)
  sta.b UF_A
  sep #$20
  .ACCU 8
  lda.l ROWBK,x
  sta.b UF_C+2
  lda.l ROWBK+2,x
  sta.b UF_B+2
  lda.l ROWBK-2,x
  sta.b UF_A+2
  plx
  cpy.b UF_END
  bcs @popl
  lda [UF_C],y
  cmp.b UF_WALL
  bcs @popl
@left:
  cpy.b UF_L
  beq @go
  dey
  lda [UF_C],y
  cmp.b UF_WALL
  bcs +
  dex
  bra @left
@popl:
  rep #$20
  jmp @pop
+ iny
@go:
  .ACCU 8
  stz.b UF_UP
  stz.b UF_DOWN
@right:                         ; (a stretch between two walls is reached as a whole or not at all)
  lda #2
  sta.w URL,x
  lda.w URL-UW,x
  bne @noup
  lda [UF_A],y
  cmp.b UF_WALL
  bcs @noup
  lda.b UF_UP
  bne @down
  inc.b UF_UP
  rep #$20
  .ACCU 16
  lda.b UF_ROW
  sec
  sbc #$0100
  jsr UPush
  sep #$20
  .ACCU 8
  bra @down
@noup:
  stz.b UF_UP
@down:
  lda.w URL+UW,x
  bne @nodown
  lda [UF_B],y
  cmp.b UF_WALL
  bcs @nodown
  lda.b UF_DOWN
  bne @on
  inc.b UF_DOWN
  rep #$20
  .ACCU 16
  lda.b UF_ROW
  clc
  adc #$0100
  jsr UPush
  sep #$20
  .ACCU 8
  bra @on
@nodown:
  stz.b UF_DOWN
@on:
  inx
  iny
  cpy.b UF_END
  bcs @popl
  lda [UF_C],y
  cmp.b UF_WALL
  bcc @right
  bra @popl
.ACCU 16
UPush:                          ; A = row * 256, Y = column in the map; keeps X, Y
  phx
  phy
  clc
  adc 1,s
  sec
  sbc.b UF_X
  ply
  ldx.b UF_SP
  cpx #USTMAX
  bcs +
  sta.w UKL,x
  inx
  inx
  stx.b UF_SP
+ plx
  rts
USign:                          ; A = a byte with a sign: below 0 -> 0
  and #$00FF
  cmp #$0080
  bcc +
  lda #0
+ rts
UWant:                          ; cell tx, ty: carry set = it is reached; keeps nothing
  lda.w UON
  beq @yes
  lda tx
  sec
  sbc.w UX
  cmp #UW
  bcs @no
  sta.w UTM
  lda ty
  sec
  sbc.w UY
  cmp #UH
  bcs @no
  asl a
  tax
  lda.w URows,x
  adc.w UTM
  tax
  lda.l UREACH,x
  and #$00FF
  cmp #2
  rts                           ; (0, 1: carry clear; 2: set)
@yes:
  sec
  rts
@no:
  clc
  rts
UPlace:                         ; cell tx, ty -> X = byte in USHOWN, UBIT = its bit
  lda tx
  and #$0007
  asl a
  tax
  lda.w UBits,x
  sta.w UBIT
  lda ty
  and #$001F
  asl a
  asl a
  asl a
  sta.w UTM
  lda tx
  and #$003F
  lsr a
  lsr a
  lsr a
  ora.w UTM
  tax
  rts
UnseenWord:                     ; from CellWord: A = tile of the cell tx, ty -> its map word, or the dark one; remembers which
  pha
  jsr UWant
  bcc @dark
  jsr UPlace
  lda.l USHOWN,x
  ora.w UBIT
  sta.l USHOWN,x
  pla
  asl a
  tax
  lda.w CELLW,x
  rts
@dark:
  jsr UPlace
  lda.w UBIT
  eor #$FFFF
  and.l USHOWN,x
  sta.l USHOWN,x
  pla
  lda.w UDARK
  rts
UnseenStep:                     ; in every picture, after scrolling: four rows of the picture; cells that are not as they should be go to the queue
  lda.w UPASS
  bne +
  rts
+ lda #4
  sta.w UCNT
@row:
  lda qlen                      ; room for a whole row?
  cmp #(128-34)*4
  bcs @end
  lda celly
  clc
  adc.w UROW
  sta ty
  lda cellx
  sec
  sbc.w UX
  cmp #UW-32
  bcs @slow                     ; the view is not within the window: one by one
  jsr URowFast
  bra @did
@slow:
  lda cellx
  sta tx
  lda #33
  sta cnt
@cell:
  jsr UPlace
  lda.l USHOWN,x
  and.w UBIT
  sta.w UTM+$10                 ; ($021A: shown now)
  jsr UWant
  lda #0
  bcc +
  inc a
+ ldx.w UTM+$10
  beq +
  eor #1
+ cmp #0
  beq @same
  jsr QueueCell
@same:
  inc tx
  dec cnt
  bne @cell
@did:
  inc.w UROW
  lda.w UROW
  cmp #17
  bcc @more
  stz.w UROW
  stz.w UPASS
@end:
  rts
@more:
  dec.w UCNT
  bne @row
  rts
URowFast:                       ; A = first column of the view in the window: the row ty of the view against the picture. Eight cells at once where all are shown or all are dark
  sta.w UTM
  lda ty
  sec
  sbc.w UY
  cmp #UH
  bcc +
  lda #UH                       ; (the row of 1 behind the window)
+ asl a
  tax
  lda.w URows,x
  clc
  adc.w UTM
  pha
  lda cellx
  sta tx
  jsr UPlace                    ; X = byte, UBIT = bit
  txy
  lda tx
  sta.w $0200+UV_COL
  lda #33
  sta.w $0200+UV_N
  lda.w UBIT
  sta.w $0200+UV_BIT
  plx
  phb
  phd
  pea $7F7F
  plb
  plb
  lda #$0200
  tcd
  sep #$20
  .ACCU 8
@loop:
  lda.b UV_BIT
  cmp #1
  bne @one
  lda.b UV_N
  cmp #8
  bcc @one
  lda.w USL,y
  beq @dark
  inc a
  bne @one
  lda.w URL,x
  and.w URL+1,x
  and.w URL+2,x
  and.w URL+3,x
  and.w URL+4,x
  and.w URL+5,x
  and.w URL+6,x
  and.w URL+7,x
  and #2
  beq @one
  bra @eight
@dark:
  lda.w URL,x
  ora.w URL+1,x
  ora.w URL+2,x
  ora.w URL+3,x
  ora.w URL+4,x
  ora.w URL+5,x
  ora.w URL+6,x
  ora.w URL+7,x
  and #2
  bne @one
@eight:
  rep #$20
  .ACCU 16
  txa
  clc
  adc #8
  tax
  jsr @byte
  sep #$20
  .ACCU 8
  lda.b UV_N
  sec
  sbc #8
  sta.b UV_N
  bne @loop
  bra @end
@one:
  lda.w USL,y
  and.b UV_BIT
  beq @isdark
  lda.w URL,x
  and #2
  bne @next
  bra @other
@isdark:
  lda.w URL,x
  and #2
  beq @next
@other:                         ; it has to change
  phx
  phy
  phb
  phk
  plb
  rep #$20
  .ACCU 16
  lda #DPAGE
  tcd
  lda cellx
  clc
  adc #33
  sec
  sbc.w $0200+UV_N
  sta tx
  jsr QueueCell
  lda #$0200
  tcd
  plb
  ply
  plx
  sep #$20
  .ACCU 8
@next:
  inx
  asl.b UV_BIT
  bne +
  lda #1
  sta.b UV_BIT
  rep #$20
  jsr @byte
  sep #$20
+ dec.b UV_N
  beq @end
  jmp @loop
@end:
  rep #$20
  .ACCU 16
  pld
  plb
  rts
@byte:                          ; the next byte of the row (64 columns, then from the start)
  .ACCU 16
  tya
  inc a
  and #$0007
  sta.b UV_COL
  tya
  and #$00F8
  ora.b UV_COL
  tay
  rts
URows:
  .dw 0, 38, 76, 114, 152, 190, 228, 266, 304, 342, 380, 418, 456, 494, 532, 570, 608
UBits:
  .dw 1, 2, 4, 8, 16, 32, 64, 128
; --- tiles of the map that get other dots while the game runs (figures of areas $3C, $3E, $46, $4C)
.DEFINE TBUF    $7F7000         ; their dots, 1 KB; TQN = bytes in it, TQE = 4 * blocks
.DEFINE TQ      $0234           ; 32 blocks: address in the video memory, where they begin in TBUF
.DEFINE TTM     $02B8
.DEFINE UHT     $02BA
.DEFINE UHB     $02BC
.ACCU 8
.INDEX 8
TileAddr:                       ; X:A = address in the original's video memory; its tiles begin at $2C63 * 256, ours at $2000
  php
  pha
  phx
  sta.w TTM
  txa
  sec
  sbc.w $2C63
  clc
  adc #$20
  sta.w TTM+1
  rep #$30
  .ACCU 16
  .INDEX 16
  lda.w TQE
  cmp #128
  bcc +
  stz.w TQE                     ; too many: begin again
  stz.w TQN
+ ldx.w TQE
  lda.w TTM
  sta.w TQ,x
  lda.w TQN
  sta.w TQ+2,x
  inx
  inx
  inx
  inx
  stx.w TQE
  sep #$30
  .ACCU 8
  .INDEX 8
  plx
  pla
  plp
  rtl
TilePut:                        ; one byte more
  php
  phx
  rep #$10
  .INDEX 16
  ldx.w TQN
  cpx #1024
  bcs +
  sta.l TBUF,x
  inx
  stx.w TQN
+ sep #$10
  .INDEX 8
  plx
  plp
  rtl
.INDEX 16
.ACCU 16
UHidden:                        ; A = column, DCY = row of a map cell: carry set if the picture shows it dark. Keeps A; 16 bits
  pha
  lda.w UON
  beq @no
  lda.w DCY
  and #$001F
  asl a
  asl a
  asl a
  sta.w UHT
  lda 1,s
  and #$0007
  asl a
  tax
  lda.l UBits,x
  sta.w UHB
  lda 1,s
  and #$003F
  lsr a
  lsr a
  lsr a
  ora.w UHT
  tax
  lda.l USHOWN,x
  and.w UHB
  bne @no
  pla
  sec
  rtl
@no:
  pla
  clc
  rtl
.ACCU 8
TileShow:                       ; in the picture change: 8-bit A, 16-bit X and Y
  ldx.w TQE
  beq @out
  lda #$80
  sta $2115
  ldx #$1801
  stx $4300
  lda #$7F
  sta $4304
  ldx.w TQE                     ; an end behind the last one
  rep #$20
  .ACCU 16
  lda.w TQN
  sta.w TQ+2,x
  ldx #0
- lda.w TQ,x
  sta $2116
  lda.w TQ+2,x
  clc
  adc #TBUF&$FFFF
  sta $4302
  lda.w TQ+6,x
  sec
  sbc.w TQ+2,x
  beq +
  sta $4305
  sep #$20
  .ACCU 8
  lda #1
  sta $420B
  rep #$20
  .ACCU 16
+ inx
  inx
  inx
  inx
  cpx.w TQE
  bne -
  stz.w TQE
  stz.w TQN
  sep #$20
  .ACCU 8
@out:
  rts
; --- the water canal (area $48): whole blocks of the map's tiles from the ROM, a part of them in every picture change
.DEFINE WPART   832             ; bytes in one picture change
.ACCU 16
.INDEX 16
WaterTiles:                     ; from PutPictures: PACKPTR (address, bank), PACKW words, to $12 in the original's video memory; its tiles begin at $2C63 * 256, ours at $2000
  lda.w $2C63
  and #$00FF
  xba
  sta.w TTM
  lda.b $12
  sec
  sbc.w TTM
  clc
  adc #$2000
  sta.w TTM
  ldx #0                        ; one for the same place is out of date
- cpx.w WQN
  bcs @new
  lda.w WQ+4,x
  cmp.w TTM
  beq @put
  txa
  clc
  adc #8
  tax
  bra -
@new:
  cpx #24
  bcc +
  ldx #16
+ txa
  clc
  adc #8
  sta.w WQN
@put:
  lda.w PACKPTR
  sta.w WQ,x
  lda.w PACKPTR+2
  and #$00FF
  sta.w WQ+2,x
  lda.w TTM
  sta.w WQ+4,x
  lda.w PACKW
  asl a
  sta.w WQ+6,x
  rtl
.ACCU 8
WaterShow:                      ; in the picture change: 8-bit A, 16-bit X and Y
  ldx.w WQN
  beq @out
  lda #$80
  sta $2115
  ldx #$1801
  stx $4300
  ldx.w WQ+4
  stx $2116
  ldx.w WQ
  stx $4302
  lda.w WQ+2
  sta $4304
  rep #$20
  .ACCU 16
  lda.w WQ+6
  cmp #WPART+1
  bcc +
  lda #WPART
+ sta $4305
  sta.w TTM
  clc
  adc.w WQ
  sta.w WQ
  lda.w TTM
  lsr a
  clc
  adc.w WQ+4
  sta.w WQ+4
  lda.w WQ+6
  sec
  sbc.w TTM
  sta.w WQ+6
  sep #$20
  .ACCU 8
  php
  lda #1
  sta $420B
  plp
  bne @out
  rep #$20                      ; done: the others move up
  .ACCU 16
  ldx #0
- lda.w WQ+8,x
  sta.w WQ,x
  inx
  inx
  cpx #16
  bne -
  lda.w WQN
  sec
  sbc #8
  sta.w WQN
  sep #$20
  .ACCU 8
@out:
  rts
; --- scene 30: the sky behind the landscape. The original writes one of three pictures of 40 x 24 cells over the map's cells of tile 0, row by row, in layers that drift at three speeds ($72CF-$72D1, here $7EF2CF)
.DEFINE SKYBK   $E9             ; tools/sky2.py: 256 tiles, 960 map words, three times
.DEFINE SKYBUF  $7F7400         ; 16 rows of 64 words on their way to the video memory
.DEFINE SKYSRC  $02C4           ; the picture's map words
.DEFINE SKYTIL  $02C6           ; and its tiles
.DEFINE SKYROW  $02C8           ; row of the picture (24 and more: none), its first column
.DEFINE SKYCOL  $02CA
.DEFINE SKYX    $02CC
.DEFINE SKYA    $02CE
.DEFINE SKYN    $02D0
.DEFINE SKYB    $02D2
.DEFINE SKYANY  $02D4
.DEFINE SKSRC   $02F2           ; pointers while a row is made: the sky's words, the row on its way
.DEFINE SKDST   $02F5
.DEFINE SKSEG   $02F8           ; bytes: up to the end of the sky's row, of the map
.DEFINE SKLIM   $02FA
.DEFINE SKYKX   $02FC
.DEFINE SKYKEY  $7F7C00         ; 16 rows: map row, camera column, row and column of the sky
.ACCU 16
.INDEX 16
SkyNew:                         ; a new scene is made: which sky, if any
  stz wdman
  lda #256
  sta.w SLOTTOP
  stz.w SKYON
  lda scene
  cmp #30
  bne @out
  ldx #4
  lda.l $7E2AD2
  and #$0010
  bne +
  ldx #2
  lda.l $7E2ACD
  and #$0001
  bne +
  ldx #0
+ lda.w @tiles,x
  sta.w SKYTIL
  clc
  adc #$2000
  sta.w SKYSRC
  lda.w @sets,x                 ; its colours: the original's set 3, or 4, or 5 and 6
  sta.w USET+6
  lda #6*32
  sta.w USET+8
  lda #192
  sta.w SLOTTOP
  inc.w SKYON
  ldx #120                      ; no row is there yet
  lda #$FFFF
- sta.l SKYKEY,x
  txa
  sec
  sbc #8
  tax
  lda #$FFFF
  cpx #$8000
  bcc -
@out:
  rts
@tiles:
  .dw $8000, $A780, $CF00
@sets:
  .dw 3*32, 4*32, 5*32
  .ACCU 8
SkyTiles:                       ; 96 behind the landscape's 160 (tiles $A0-$FF of the map), 128 in the last quarter of the sprites' video memory ($380-$3FF), which this scene does without: the ghost and Adol need 72 places
  ldx.w SKYON
  beq +
  jsr Dark
  ldx #$2A00
  ldy.w SKYTIL
  lda #SKYBK
  jsr SrcVram
  ldx #96*32
  jsr Go
  ldx #$5800
  stx $2116
  ldx #128*32
  jsr Go
+ rts
  .ACCU 16
SkyLine:                        ; A = row of cells below the camera -> SKYROW, SKYCOL. Carry set: no sky so far down
  sta.w SKYROW
  lda.l $7E31BF
  and #$00FF
  cmp #3
  bcs +
  tax
  lda.l $7EE803,x
  bra ++
+ lda.l $7E0065
  sec
  sbc #$0030
  and #$00FF
  tax
  lda.l $7EE808,x
++ and #$00FF
  clc
  adc.w SKYROW
  and #$00FF
  sta.w SKYROW
  cmp #24
  bcs @out
  sta.w SKYCOL
  lda.l $7EE820
  and #$00FF
  adc.w SKYCOL
  tax
  stz.w SKYCOL
  lda.l $7EE8A8,x               ; its layer: 0 stands still
  and #$00FF
  beq @none
  tax
  lda.l $7EF2CE,x
  clc
  adc.l $7E0063
  adc #2
  and #$00FF
- cmp #40
  bcc +
  sbc #40
  bra -
+ sta.w SKYCOL
@none:
  clc
@out:
  rts
SkyAt:                          ; row and first column are known: A = column from the camera, 0-39 -> its map word
  clc
  adc.w SKYCOL
  cmp #40
  bcc +
  sbc #40
+ asl a
  sta.w SKYA
  lda.w SKYROW                  ; * 80
  asl a
  asl a
  adc.w SKYROW
  asl a
  asl a
  asl a
  asl a
  adc.w SKYA
  adc.w SKYSRC
  tax
  lda.l SKYBK<<16,x
  rts
SkyCell:                        ; from CellWord: a cell of tile 0 at tx, ty
  lda ty
  sec
  sbc.l $7E0065
  cmp #16
  bcs @plain
  jsr SkyLine
  bcs @plain
  lda tx
  sec
  sbc.l $7E0063
  and #$007F
  cmp #40
  bcs @plain
  jmp SkyAt
@plain:
  lda.w CELLW
  rts
.ACCU 8
.INDEX 8
SkyDrift:                         ; from the logic: row $3B from the camera. Carry clear: there is no sky in it
  phb
  phd
  rep #$30
  .ACCU 16
  .INDEX 16
  lda #DPAGE
  tcd
  phk
  plb
  lda.w SKYON
  bne +
  jmp @done
+
  lda.w WOPEN                   ; a window lies over the map
  beq +
  jmp @done
+
  lda wdman
  cmp #256-32
  bcc +
  jmp @done
+
  lda.l $7E003B
  and #$00FF
  pha
  clc
  adc.l $7E0065
  sta ty
  pla
  jsr SkyLine
  bcc +
  jmp @empty
+
  lda ty
  cmp maph
  bcc +
  jmp @empty
+
  and #$000F
  asl a
  asl a
  asl a
  sta.w SKYKX
  tax
  lda.l SKYKEY,x                ; the row as it was drawn last: the same map row, camera, row and column of the sky? Then it is there already
  cmp ty
  bne @draw
  lda.l SKYKEY+2,x
  cmp.l $7E0063
  bne @draw
  lda.l SKYKEY+6,x
  cmp #$FFFF                    ; no sky in it, wherever the clouds are
  bne +
  jmp @empty
+
  lda.l SKYKEY+4,x
  cmp.w SKYROW
  bne @draw
  lda.l SKYKEY+6,x
  cmp.w SKYCOL
  bne @draw
  jmp @done
@draw:
  lda ty
  and #$000F
  xba
  lsr a
  clc
  adc #SKYBUF&$FFFF
  sta.w SKYB
  lda #SKYBK                    ; (16 bits: the byte behind each bank is written, too, so in this order)
  sta.w SKSRC+2
  lda.w SKYB
  sta.w SKDST
  lda #SKYBUF>>16
  sta.w SKDST+2
  stz.w SKYANY
  lda.w SKYROW                  ; the sky's row: * 80
  asl a
  asl a
  adc.w SKYROW
  asl a
  asl a
  asl a
  asl a
  adc.w SKYSRC
  sta.w SKSRC
  lda.w SKYCOL
  asl a
  adc.w SKSRC
  sta.w SKSRC
  lda mapw                      ; so many of the 40 cells lie in the map
  sec
  sbc.l $7E0063                 ; (the camera can stand left of the map: -1)
  bpl +
  lda #0
+ cmp #40
  bcc +
  lda #40
+ asl a
  sta.w SKLIM
  lda #40                       ; up to here the sky's row goes on, then it begins again
  sec
  sbc.w SKYCOL
  asl a
  cmp.w SKLIM
  bcc +
  lda.w SKLIM
+ sta.w SKSEG
  lda ty
  asl a
  tax
  lda ROWLO,x
  clc
  adc.l $7E0063
  pha
  lda ROWBK,x
  sep #$20
  .ACCU 8
  pha
  plb                           ; the map's row
  rep #$20
  .ACCU 16
  plx
  lda #$0200                    ; our variables lie there
  tcd
  ldy #0
  lda.l $7E0063
  bpl @in
@left:                          ; cells left of the map
  pha
  lda #$0100
  sta [SKDST&$FF],y
  iny
  iny
  inx
  pla
  inc a
  bne @left
@in:
  cpy SKSEG&$FF
  bcs @segment
@cell:
  lda.w $0000,x
  and #$00FF
  bne @land
  lda [SKSRC&$FF],y
  sta [SKDST&$FF],y
  sta SKYANY&$FF
@next:
  inx
  iny
  iny
  cpy SKSEG&$FF
  bcc @cell
@segment:
  cpy SKLIM&$FF
  bcs @rest
  lda SKSRC&$FF
  sec
  sbc #80
  sta SKSRC&$FF
  lda SKLIM&$FF
  sta SKSEG&$FF
  bra @cell
@land:
  phx
  asl a
  tax
  lda.l $7E0000+CELLW,x
  plx
  sta [SKDST&$FF],y
  bra @next
@rest:
  cpy #80
  bcs +
  lda #$0100                    ; outside the map
  sta [SKDST&$FF],y
  iny
  iny
  bra @rest
+ phk
  plb
  lda #DPAGE
  tcd
  lda.w SKYANY
  bne +
  ldx.w SKYKX                   ; no sky: that is worth remembering, too
  lda ty
  sta.l SKYKEY,x
  lda.l $7E0063
  sta.l SKYKEY+2,x
  lda #$FFFF
  sta.l SKYKEY+6,x
  jmp @empty
+
  ldx.w SKYKX
  lda ty
  sta.l SKYKEY,x
  lda.l $7E0063
  sta.l SKYKEY+2,x
  lda.w SKYROW
  sta.l SKYKEY+4,x
  lda.w SKYCOL
  sta.l SKYKEY+6,x
  lda.l $7E0063                 ; to the map: in pieces, for its halves lie apart
  and #$003F
  sta.w SKYA
  lda #40
  sta.w SKYN
@piece:
  lda.w SKYA
  and #$001F
  sta.w SKYX
  lda #32
  sec
  sbc.w SKYX
  cmp.w SKYN
  bcc +
  lda.w SKYN
+ sta.w SKYX                    ; so many
  ldy wdman
  asl a
  sta.w WDMA+4,y
  lda.w SKYB
  sta.w WDMA+2,y
  lda ty                        ; place: row * 32 + column, +$400 for the right half, +$800 for the lower one
  and #$001F
  asl a
  asl a
  asl a
  asl a
  asl a
  sta.w WDMA,y
  lda.w SKYA
  and #$001F
  ora.w WDMA,y
  sta.w WDMA,y
  lda.w SKYA
  and #$0020
  beq +
  lda #$0400
+ ora.w WDMA,y
  sta.w WDMA,y
  lda ty
  and #$0020
  beq +
  lda #$0800
+ ora.w WDMA,y
  sta.w WDMA,y
  tya
  clc
  adc #8
  sta wdman
  lda.w SKYX                    ; the next piece's dots follow
  asl a
  adc.w SKYB
  sta.w SKYB
  lda.w SKYA
  clc
  adc.w SKYX
  and #$003F
  sta.w SKYA
  lda.w SKYN
  sec
  sbc.w SKYX
  sta.w SKYN
  beq @done
  jmp @piece
@done:
  sec
  bra +
@empty:
  clc
+ sep #$30
  .ACCU 8
  .INDEX 8
  pld
  plb
  rtl
.ENDS
.ENDIF
