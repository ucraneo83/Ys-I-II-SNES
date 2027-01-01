; Starting the original's program, and loading: what it reads from the disc comes converted from ROM bank $C0 on
; (port/conv_logic.py). Called with JSL from the translated logic: 8-bit registers, direct page 0, data bank $7E.
.DEFINE FILES   $C08000         ; per file: bank of the 32 KB image, 0, address of the list of packed blocks
.DEFINE FADETAB $C09000         ; 8 levels of brightness * 512 colours
.DEFINE WINTILES $C0B000        ; 256 tiles for windows: 0 empty, frames and 8x8 letters, from TGLYPH on 96 letters of 2
.DEFINE WINCODES $C0D000        ; tile number of the original's 256 letter tiles
.DEFINE TGLYPH  64
.DEFINE COLTAB  $C0E000         ; the original's 512 colours
.DEFINE BLOCKS  $7FA000         ; per 256 words of the original's video memory: where the pictures lie (address, bank)
.DEFINE CGBUF   $7FA200         ; our colours: 6 sets for the map, 8 for sprites (from byte 256 on)
.DEFINE CGPREV  $7F6D00         ; what they were made from (the same places: 512 bytes; the start clears both)
.DEFINE LMB     $7F6F00         ; the 20 cells that cover the edge of the light (MaskEdge): the first one + $8000, 0 = none
.DEFINE LMT     $7F6F02
.DEFINE LMS     $7F6F10         ; which quarters of each cover (by the low five bits of its number)
.DEFINE PACKFILE $0520          ; the file read last
.DEFINE PACKPTR $0522           ; pictures of the block asked for last (address, bank)
.DEFINE PACKN   $0526           ; 256-word blocks
.IF BOOK == 2
.DEFINE PACKW   $02F0           ; and its words (tiles of the map)
.ENDIF
.DEFINE FADEM   $0528           ; colour sets still to do
.DEFINE FADEL   $052C

.BASE $A0
.BANK 5 SLOT 0
.ORG $1000
.SECTION "load" FORCE
.ACCU 8
.INDEX 8
StartScene:                     ; -> $6D, $6E = scene and entry of a new game
  lda.w DPAGE+start+1
  sta.b $6E
  lda.w DPAGE+start             ; TEST: another one, + 1
  bne +
  lda #SCSTART                  ; the harbour; the village of Lance
+ dec a
  sta.b $6D
  rtl
LogicInit:                      ; from ys.asm, once
  php
  phb
  phd
  rep #$30
  .ACCU 16
  .INDEX 16
  lda #0
  tcd
  ldx #0
- sta.l $7E2200,x
  inx
  inx
  cpx #$DE00
  bne -
  ldx #0
- sta.l $7F0000,x
  inx
  inx
  bne -
  phk
  plb
  ldx #IMG80&$FFFF              ; tables and variables of banks $80, $81; bank $83 is only needed for the start
  ldy #$4000
  lda #$3FFF
  .db $54, $7E, $A7             ; mvn: destination bank, source bank
  ldy #$A000
  lda #$1FFF
  .db $54, $7E, $A7
  sep #$30
  .ACCU 8
  .INDEX 8
  lda #$7E
  pha
  plb
  jsr CELLS82
  lda #$A1
  sta.w PBMAP+1
  inc a
  sta.w PBMAP+2
  inc a
  sta.w PBMAP+3
  lda #$A6
  sta.w PBMAP+6
  sta.w AREABK
  lda.w DPAGE+cont              ; 255 = a new game; else the last saved one (ReadAuto)
  dec a
  sta.w $2ABA
  jsl LogicStart
  pld
  plb
  plp
  rtl

Fill:                           ; X = start, A = bytes: zeros
  .ACCU 16
  .INDEX 16
  dec a
  dec a
  stz.w $0000,x
  txy
  iny
  .db $54, $7E, $7E
  sep #$30
  .ACCU 8
  .INDEX 8
  rtl
ClearTasks:
  rep #$30
  .ACCU 16
  .INDEX 16
  ldx #$2616
  lda #$0481
  bra Fill
ClearActors:
  rep #$30
  ldx #$2E4C
  lda #$022C
  bra Fill
ClearBlocks:
  rep #$30
  ldx #$4074
  lda #$0060
  bra Fill
ClearColours:
  rep #$30
  ldx #$3800
  lda #$0800
  bra Fill
  .ACCU 8
  .INDEX 8
LoadFile:                       ; A = file: only its packed blocks matter. The area again (its number + 1 = its pictures, where a spoken text lay for a while): its list is the one of the area
  dec a
  cmp.w $2E49
  beq +
  inc a
+ sta.w PACKFILE
  rtl
LoadArea:                       ; file $2E49: 32 KB for $8000-$FFFF, and its code
  lda #45                       ; what about the music? (Song, SongWait)
  sta.l SONGW
  lda #1
  sta.l SONGK
  lda.w $2E49
  sta.w PACKFILE
  jsl AreaIn
.IF BOOK == 2
  jsl SoundArea
.ENDIF
  lda.w PACKFILE
  rep #$30
  .ACCU 16
  .INDEX 16
  and #$00FF
  asl a
  asl a
  tax
  sep #$20
  .ACCU 8
  lda.l FILES,x
  beq +
  dec a
  jsl AreaUnpack                ; (film.asm)
+ sep #$30
  .INDEX 8
  rtl

; --- packed blocks: $10,$11 = address in the file; $1E,$1F = the sprite set (tiles: does not matter)
PackSize:                       ; -> $00,$01 = words; A = high byte, zero flag = low byte is 0
  phx
  phy
  rep #$30
  .ACCU 16
  .INDEX 16
  lda.w PACKFILE
  and #$00FF
  asl a
  asl a
  tax
  lda.l FILES+2,x
  tax
- lda.l $C00000,x
  cmp #$FFFF
  beq @none
  cmp.b $10
  bne @next
  lda.l $C00002,x
  beq @found
  ora #$8000
  cmp.b $1E
  beq @found
@next:
  txa
  clc
  adc #10
  tax
  bra -
@none:
  sep #$30
  .ACCU 8
  .INDEX 8
  jsl Trap
  .ACCU 16
  .INDEX 16
@found:
  lda.l $C00004,x
  sta.b $00
.IF BOOK == 2
  sta.w PACKW
.ENDIF
  clc
  adc #255
  xba
  and #$00FF
  sta.w PACKN
  lda.l $C00006,x
  sta.w PACKPTR
  lda.l $C00008,x
  sta.w PACKPTR+2
  sep #$30
  .ACCU 8
  .INDEX 8
  ply
  plx
  lda.b $00
  php
  lda.b $01
  plp
  rtl
PutPictures:                    ; to $13 * 256 in the original's video memory
  phx
  rep #$30
  .ACCU 16
  .INDEX 16
  lda.w PACKPTR+2
  and #$00FF
  beq @done
  lda.w PACKPTR+2
  bit #$FF00                    ; the tiles of a portrait?
  beq +
.IF BOOK == 2
  bit #$0400                    ; or tiles of the map (the water canal)
  bne @map
.ENDIF
  bit #$0200                    ; or the icons of a menu
  bne @icons
  sep #$30
  jsl HouseTiles
  jsl PanelWipe
  rep #$30
  bra @done
.IF BOOK == 2
@map:
  jsl WaterTiles
  .ACCU 16
  .INDEX 16
  bra @done
.ENDIF
@icons:
  jsr IconPictures
  .ACCU 16
  .INDEX 16
  lda #ICCELL/4
  sec
  bra ++
+ lda.b $13
  and #$007F
  clc
++ php
  asl a
  asl a
  tax
- lda.w PACKPTR
  sta.l BLOCKS,x
  lda.w PACKPTR+2
  sta.l BLOCKS+2,x
  lda.w PACKPTR
  clc
  adc #512
  bne +
  lda #$8000                    ; the next bank
  inc.w PACKPTR+2
+ sta.w PACKPTR
  inx
  inx
  inx
  inx
  dec.w PACKN
  bne -
  plp
  bcs @done
  jsr ForgetCells
@done:
  sep #$30
  .ACCU 8
  .INDEX 8
  plx
  rtl
.ACCU 16
.INDEX 16
ForgetCells:                    ; the pictures in our video memory are not valid any more
  stz.w DISON
  ldx #$00FE
  lda #0
- sta.l MASKST,x
  dex
  dex
  bpl -
  ldx #$01FE
  lda #$FFFF
  stz.w PKOK                    ; (the portrait is drawn anew)
  lda #0                        ; (no cells for the edge of the light)
  sta.l LMB
  lda #$FFFF
- sta.w SLOTOF,x
  dex
  dex
  bpl -
  ldx #$00FE
- sta.w KEY,x
  stz.w USED,x
  dex
  dex
  bpl -
  ldx #$0016
- sta.w SPALOF,x
  dex
  dex
  bpl -
  rts

.ACCU 8
.INDEX 8
SceneMap:                       ; the map of scene $6D
  jsl LoadScene
  rtl
FadeStep:                       ; X = the fade's task: $2826, $2856, $2886, $28B6 = one bit per colour set; $3800 -> $3C00
  lda.w $2826,x
  sta.w FADEM
  lda.w $2856,x
  sta.w FADEM+1
  lda.w $2886,x
  sta.w FADEM+2
  lda.w $28B6,x
  sta.w FADEM+3
  rep #$30
  .ACCU 16
  .INDEX 16
  lda.b $8B
  and #7
  xba
  asl a
  asl a
  sta.w FADEL
  ldx #0
@set:
  lsr.w FADEM+2
  ror.w FADEM
  bcc @next
  ldy #16
- lda.w $3800,x
  and #$01FF
  asl a
  ora.w FADEL
  phx
  tax
  lda.l FADETAB,x
  plx
  sta.w $3C00,x
  inx
  inx
  dey
  bne -
  bra +
@next:
  txa
  clc
  adc #32
  tax
+ cpx #$0400
  bne @set
  sep #$30
  .ACCU 8
  .INDEX 8
  ldx.b $22
  rtl
AutoSave:                       ; the game packs scene, place, life, gold, experience and gear into $30B5
  lda.w $2C43
  beq +
.IF BOOK == 1
  jsl F82_698D
.ELSE
  jsl F82_69D6
.ENDIF
  jsl WriteAuto                 ; and in file 0 of the battery memory
+ rtl
EnemyLife:                      ; an enemy was hit: for the status area
  ldx.b $22
  lda.w $2A36,x
  sta.w DPAGE+ehp
  sta.w $366C
  lda.w $28E6,x
  sta.w DPAGE+ehpmax
  sta.w $366D
  lda #1
  sta.w $366B
  rtl
EnemyGone:
  stz.w DPAGE+ehp
  stz.w DPAGE+ehpmax
  stz.w $366C
  stz.w $366D
  rtl
.ENDS
