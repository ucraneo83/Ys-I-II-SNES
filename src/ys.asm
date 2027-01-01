; Ys I & II for the SNES - milestone 5: the original's own logic (port/translate.py) in the original playing field 1:1, border, status area.
.INCLUDE "book.inc"            ; made by the build: BOOK (1, 2), SCNUM (scenes with a map), SCSTART (the first scene + 1), ICONTAB (a table of the original's menus)
.MEMORYMAP
  SLOTSIZE $8000
  DEFAULTSLOT 0
  SLOT 0 $8000
.ENDME
.ROMBANKSIZE $8000
.ROMBANKS 16
.EMPTYFILL $00
.SNESHEADER
  ID "YSPT"
  NAME "YS BOOK I            "
  FASTROM
  LOROM
  CARTRIDGETYPE $02             ; with 8 KB of battery memory
  ROMSIZE $08
  SRAMSIZE $03
  COUNTRY $01
  LICENSEECODE $00
  VERSION $00
.ENDSNES
.SNESNATIVEVECTOR
  COP Stub
  BRK Stub
  ABORT Stub
  NMI NmiEntry
  IRQ Stub
.ENDNATIVEVECTOR
.SNESEMUVECTOR
  COP Stub
  ABORT Stub
  NMI Stub
  RESET Reset
  IRQBRK Stub
.ENDEMUVECTOR

; --- data behind the program (tools/conv_ys1.py)
.DEFINE SCBANK   $810000        ; its bank, for addresses in it
.DEFINE SCENES   $818000        ; 32 bytes per scene: map address, bank, width, height, outside tile, ring, tile set address, bank,
                                ; triggers address, count
.DEFINE TRIGBANK $810000        ; 16 bytes each: x, y, width, height, directions, exit?, scene, entry, arrival x, y, direction, steps
.DEFINE UICOL    $8C20          ; bank $82 (tools/conv_ui.py)
.DEFINE UIMAP    $9000
.DEFINE TXT      $829800        ; 6 colour sets of 96 map words
.DEFINE NAMES    $829D00        ; 16 letters per scene
.DEFINE BARS     $82A100        ; 9 fillings in 2 colours, left end, right end
.DEFINE ICON     $82A140        ; map word of the first icon tile
.DEFINE ITEMS    $82A180        ; 4 map words for each thing from number $14 on
.DEFINE ITPICS   $A300          ; and its 4 tiles in the same bank: those of the thing in his hand are tiles 508-511
.DEFINE ITVRAM   $7FC0
.DEFINE UITILES  $C000
.DEFINE FIELDTOP 16             ; the field takes lines 16-143
.DEFINE WHITE    0
.DEFINE YELLOW   192
.DEFINE ORANGE   384
.DEFINE MAGENTA  576
.DEFINE CYAN     768
.DEFINE GREEN    960

.DEFINE DPAGE $1F00             ; our direct page; $0000-$01FF belong to the original's zero page and stack
.ENUM $10
camx   dw
camy   dw
cellx  dw                       ; camera in cells, as last drawn
celly  dw
adx    dw                       ; Adol on the map (dots; top left of his picture)
ady    dw
pad    dw
qlen   dw
tx     dw
ty     dw
cnt    dw
tmp    dw
tmp2   dw
ready  dw                       ; 1 = a frame is prepared for the vertical blank
frames dw
late   dw                       ; blanks that found no frame ready
acx    dw                       ; Adol's cell: left edge, middle line of the picture
acy    dw
tile   dw
mdst   dw
scene  dw
phase  dw                       ; 0 play, 1 leaving
bright dw
mapw   dw                       ; cells
maph   dw
mapwd  dw                       ; dots
maphd  dw
outside dw
ring   dw                       ; 1 = the map closes to a ring of 256 cells
tseto  dw
tsetb  dw
ptr    dw
ptrb   dw
loadn  dw                       ; scenes loaded
padold dw
lv     dw                       ; what the status area shows
hp     dw
hpmax  dw
expl   dw
exph   dw
nextl  dw
nexth  dw
gold   dw
strg   dw
defn   dw
eqsw   dw                       ; sword, shield, armour, ring: 0-4, 255 = none
eqsh   dw
eqar   dw
eqri   dw
eqit   dw                       ; the item in his hand: $14-$31, 255 = none
itnow  dw                       ; the one whose tiles are in video memory
itnew  dw                       ; tiles to load in the next blank, 0 = none
ehp    dw                       ; the enemy he fights; ehpmax 0 = nobody
ehpmax dw
prow   dw                       ; status line to refresh next
pout   dw
pset   dw
numl   dw
numh   dw
barn   dw
vend   dw                       ; screen line at which the last scene upload ended (for tests)
lock   dw                       ; 1 = test of the logic alone
wdman  dw
wleft  dw
wcol   dw
wcells dw
wput   dw
nbs    dw                       ; our first column of a small window over a house
nrow   dw
oaml   dw
oamhi  dw
redraw dw
start  dw
house  dw                       ; 1 = a house: portrait and text panel
nofit  dw                       ; TEST: windows stay at the original's place
loaddn dw
pcx    dw
pcy    dw
ax     dw
ay     dw
offx   dw
offy   dw
oamn   dw
upn    dw
stamp  dw
maskc  dw
aflag  dw
patb   dw
pcs    dw
partf  dw                       ; flags of a part of a picture
clsc   dw                       ; first colour set of the class
frozen dw                       ; 1 = LOAD or SAVE is open: the original's scroll values mean another page
cont   dw                       ; 1 = go on with the last saved game
preview dw                      ; 1 = the status area shows a saved game
skipc  dw                       ; 1 = the cursor of a menu is drawn already
attrb  dw
attr   dw
px     dw
py     dw
pcell  dw
shape  dw
wide   dw
high   dw
flipx  dw
flipy  dw
row    dw
colm   dw
gcell  dw
sx     dw
sy     dw
gsrc   dw
gbank  dw
hand   dw
cgnew  dw
upi    dw
upmax  dw                       ; pictures that still fit into this frame's vertical blank
uptmp  dw
mptr   dsb 4                    ; map row, for the original's logic
.ENDE
.DEFINE QUEUE $7F6A00           ; map changes: VRAM address, cell; 128
; the dark mines: cells from tile DARKT on have the original's dark colour set 14 (our set 5), except in the light around him
.DEFINE DARK   $0598            ; 1 = here it is dark
.DEFINE DARKT  $059A
.DEFINE LIX    $059C            ; the light: first column and row of its 12x12 cells, shape
.DEFINE LIY    $059E
.DEFINE LIP    $05A0
.DEFINE LOX    $05A2            ; as it was before
.DEFINE LOY    $05A4
.DEFINE LOP    $05A6
.DEFINE LIF    $05A8            ; first and last lit column of a row
.DEFINE LIT    $05AA
.DEFINE LOF    $05AC
.DEFINE LOT    $05AE
.DEFINE LIROW  $05B0
.DEFINE LIEND  $05B2
.DEFINE LICOL  $05B4
.DEFINE LITMP  $05B6
.DEFINE LINP   $05C4           ; places in LightRows, new and old
.DEFINE LIOP   $05C6
.DEFINE LIADR  $05C8           ; place of the row in the map memory
.DEFINE LITM2  $05B8
.DEFINE OAM   $0600
.DEFINE QKEY    $0594           ; L ($20) or R ($10) was pressed; the byte behind it: for so many pictures it still counts (he may be between two cells) (Quick, options.asm)
.IF BOOK == 2
.DEFINE UON   $0200             ; unseen.asm
.DEFINE SKYON   $02C0           ; the scene has the drifting sky (unseen.asm)
.DEFINE SLOTTOP $02C2           ; places for sprite pictures * 2: 256, with the sky 192
.DEFINE TQN   $0230             ; moving tiles (unseen.asm)
.DEFINE TQE   $0232
.DEFINE WQN   $02D6           ; tiles of the map on their way from the ROM: 8 * blocks (3 at most)
.DEFINE WQ    $02D8           ; address, bank, place in the video memory, bytes
.DEFINE USET  $0220             ; the original's colour set (* 32) of each of our six for the map
.ENDIF
.DEFINE KEY   $0300             ; the sprite pictures in the video memory: 128 places; which of the original's cells is there
.DEFINE USED  $0400             ; and in which frame it was used last
.DEFINE SPALOF $0860            ; the original's 16 sprite colour sets -> ours (255 = none)
.DEFINE SPALP $0870             ; ours -> the original's
.DEFINE SETUSE $7F7C80          ; per set of ours: the picture (stamp) in which it was needed last
.DEFINE SETMISS $7F7C90         ; so often a figure found no set
.DEFINE ICKEEP $7F7C92          ; Ys II: which of the icons' four sets the icons on screen need (bits 0-3)
.DEFINE UPQ   $0880             ; pictures to bring: place * 2, address, bank
.DEFINE UPMAX 20
.DEFINE PORTR  $1B4A             ; a large portrait beside the field: 1 left, 2 right, 3 right without a text window, 4 game over, 0 none (port/hooks.txt)
.DEFINE PKR    $1B26             ; the large portrait is kept while nothing about it changes (Actor): 1 = looked through, 2 = drawn anew
.DEFINE PKOK   $1B2C             ; 1 = the sprite list has it whole; load.asm and menu.asm clear it when pictures go
.DEFINE PKX    $1B2E             ; what it was drawn for: actor, place, picture, flags, first and last place in the sprite list, its colours (mixed)
.DEFINE PKAX   $1B30
.DEFINE PKAY   $1B32
.DEFINE PKPIC  $1B34
.DEFINE PKFLAG $1B36
.DEFINE PKO    $1B38
.DEFINE PKE    $1B3A
.DEFINE PKA    $1B3C
.DEFINE PKC    $1B3E
.DEFINE LACKS  $1B4E             ; pictures that did not come into this frame
.DEFINE OAMSAV $1B50
.DEFINE PCAM   $1B4C             ; the view on its way there or back: its place, 0 = where Adol wants it
.DEFINE SOLID 127               ; the number of the picture for masks that cover everything (64-127 are letters in the original; the menus' icons use the first ones)
.DEFINE VBYTES 2560            ; bytes for windows and pictures per frame: more does not fit into the vertical blank
.DEFINE SLOTOF $0900            ; for each of the original's 512 cells: its place (255 = none)
.DEFINE ROWLO $0B00             ; address and bank of each map row
.DEFINE ROWBK $0D00
.DEFINE FADE  $1B00             ; brightness of the three parts of the screen, for HDMA
.DEFINE BACK  $1B10             ; and of colour 0
.DEFINE PANEL $1C00             ; the status area: 12 lines of the map, spread out on the screen (Spread)
.DEFINE MAPBUF $7F0000          ; the map window of a new scene
.DEFINE CELLW $1000             ; per tile: map word; flags; cover shape (copied together)
.DEFINE FLAGS $1200
.DEFINE SHAPE $1300

.BANK 0 SLOT 0
.ORG 0
.SECTION "code" FORCE
Stub:
  rti
Restart:                        ; as the RESET button would do (from the logic, any registers)
  sei
  sep #$20
  .ACCU 8
  lda #0
  sta.l $004200
  sta.l $00420C
  jsl SoundOff
Reset:
  sei
  clc
  xce
  jml Start+$800000
NmiEntry:
  jml Nmi+$800000
Start:
  rep #$38
  .ACCU 16
  .INDEX 16
  ldx #$01FF
  txs
  lda #DPAGE
  tcd
  sep #$20
  .ACCU 8
  lda #$80
  pha
  plb
  lda #$8F
  sta $2100
  stz $4200
  stz $420B
  stz $420C
  lda #1
  sta $420D                     ; fast ROM
  ldx #$2101
- stz.w $0000,x                   ; quiet picture registers (scroll ones want two writes)
  stz.w $0000,x
  inx
  cpx #$2134
  bne -
  ldx #0
- stz.w $0000,x                   ; low RAM
  inx
  cpx #$2000
  bne -
  jsl SoundLoad
  jsl Films
  lda #$09
  sta $2105                     ; mode 1, BG3 in front of all
  lda #$14
  sta $2109                     ; BG3 map at $1400
  lda #$01
  sta $210C                     ; its tiles: number 256 is at $1800
  lda #(-PANELX)&255
  sta $2111
  lda #3
  sta $2111
  lda #(-(FIELDTOP+9))&255
  sta $2112
  lda #3
  sta $2112
  lda #PANELX-4                 ; window 1: the panel
  sta $2126
  lda #255
  sta $2127
  lda #$03
  sta $2107                     ; BG1 map: 64x64 cells at $0000
  lda #$10
  sta $2108                     ; BG2 map: 32x32 cells at $1000
  lda #$62
  sta $210B                     ; BG1 tiles at $2000, BG2 at $6000
  lda #$FF
  sta $2110                     ; (line 0 of the picture is line 0 of BG2)
  sta $2110
  lda #$62
  sta $2101                     ; sprites 16x16 / 32x32, tiles at $4000
  lda #$02
  sta $212C                     ; what is on is set per part of the screen (HDMA)
  lda #$80
  sta $2115
  ldx #$1400                    ; BG3: its map all empty tiles (256+240), its tiles all zero
  stx $2116
  ldy #$0400
  ldx #$01F0
- stx $2118
  dey
  bne -
  ldy #$0800
  ldx #0
- stx $2118
  dey
  bne -
  lda #$60                      ; status area: colours, tiles, fixed map
  sta $2121
  ldy #UICOL
  lda #$82
  ldx #64
  jsr Colours
  ldx #$6000
  ldy #UITILES
  lda #$82
  jsr SrcVram
  ldx #$4000
  jsr Go
  ldx #$1000
  ldy #UIMAP
  lda #$82
  jsr SrcVram
  ldx #$0800
  jsr Go
  rep #$20
  .ACCU 16
  sep #$20                      ; tiles 256-511 of the map: an empty one, window frames, letters
  .ACCU 8
  ldx #$3000
  ldy #WINTILES&$FFFF
  lda #WINTILES>>16
  jsr SrcVram
  ldx #$2000
  jsr Go
  rep #$20
  .ACCU 16
  sep #$20
  .ACCU 8
  lda #FIELDTOP                 ; HDMA 7: brightness; the border and the status area always stay lit
  sta FADE
  lda #$0F
  sta FADE+1
  sta FADE+7
  lda #127
  sta FADE+2
  lda #1
  sta FADE+4
  sta FADE+6
  stz $4370
  stz $4371
  ldx #FADE
  stx $4372
  stz $4374
  stz $4360                     ; HDMA 6: map and sprites only inside the field
  lda #$2C
  sta $4361
  ldx #Parts
  stx $4362
  lda #$80
  sta $4364
  lda #2                        ; HDMA 5: distance between the lines of the status area
  sta $4350
  lda #$10
  sta $4351
  ldx #Spread
  stx $4352
  lda #$80
  sta $4354
  lda #3                        ; HDMA 4: colour 0 of the field alone (a flash turns it white, too); black for the border and the status area
  sta $4340
  lda #$21
  sta $4341
  ldx #BACK
  stx $4342
  stz $4344
  ldx #20
- lda.l BackTable,x
  sta BACK,x
  dex
  bpl -
  ldx #23                       ; no sprite colours yet
  lda #$FF
- sta SPALOF,x
  dex
  bpl -
  ldx #$0200                    ; the whole sprite list is unused
  stx oaml
- lda $4212
  bpl -
  lda #$F0
  sta $420C
  lda $4210
  lda #$81
  sta $4200                     ; vertical blank interrupt, automatic pad reading
  jsr StartMenu
  .ACCU 8
  jsl LogicInit

  jmp Main

; --- when there is a saved game: go on with it, or a new game? In the status area; the field is still dark
StartMenu:
  jsl OptLoad
  stz cont
  stz cont+1
  lda.l BOOT+3                  ; the beginning has just been shown: on into the new game
  cmp #'N'
  bne +
  lda #0
  sta.l BOOT+3
  rts
+ lda.l BOOT+5                  ; the title has asked already: 1 Continue, 2 Beginning
  beq @ask
  pha
  lda #0
  sta.l BOOT+5
  pla
  dec a
  eor #1
  sta cont
  rep #$20
  .ACCU 16
  jmp @start
  .ACCU 8
@ask:                           ; (without films, in the tests: a menu of its own)
  stz.w NOSAVE
  stz.w NOSAVE+1
  stz.w MROW
  stz.w MROW+1
  jsl SaveCheck
  bne +
  lda.l BOOT+4                  ; (the tests begin at once)
  cmp #$A5
  bne ++
  rts
++ inc.w NOSAVE                 ; no saved game: no line CONTINUE
  inc.w MROW
+ rep #$20
  .ACCU 16
@draw:
  lda #CYAN
  sta pset
  lda #1*64+2
  sta pout
  ldx #TxYs
  jsr Text
  lda #YELLOW
  ldx.w MROW
  beq +
  lda #WHITE
+ sta pset
  lda #5*64+4
  sta pout
  ldx.w NOSAVE
  bne @nocont
  ldx #TxCont
  jsr Text
@nocont:
  lda #YELLOW
  ldx.w MROW
  cpx #1
  beq +
  lda #WHITE
+ sta pset
  lda #7*64+4
  sta pout
  ldx #TxNew
  jsr Text
  lda #YELLOW
  ldx.w MROW
  cpx #2
  beq +
  lda #WHITE
+ sta pset
  lda #10*64+4
  sta pout
  ldx #TxSteps
  jsr Text
  lda.w CALM
  and #$00FF
  bne +
  ldx #TxOrig
  bra ++
+ ldx #TxCalm
++ jsr Text
  lda #1
  sta ready
@wait:
- sep #$20
  jsl SoundMore
  rep #$20
  lda ready
  bne -
- lda $4212
  and #1
  bne -
  lda start                     ; (TEST: a scene was chosen)
  bne @new
  lda pad
  sta padold
  lda $4218
  sta pad
  lda padold
  eor #$FFFF
  and pad
  bit #$0800                    ; up
  bne @up
  bit #$2400                    ; down, SELECT
  bne @down
  ldx.w MROW
  cpx #2
  beq @steps
  bit #$9080                    ; START, A, B
  bne @go
@nothing:
  lda #1
  sta ready
  jmp @wait
@steps:
  bit #$9380                    ; left, right too
  beq @nothing
  sep #$20
  jsl OptSteps
  rep #$20
  jmp @draw
@up:
  lda.w MROW
  dec a
  cmp.w NOSAVE
  bpl +
  lda #2
  bra +
@down:
  lda.w MROW
  inc a
  cmp #3
  bcc +
  lda.w NOSAVE
+ sta.w MROW
  jmp @draw
@new:
  stz cont
  bra @start
@go:
  stz cont
  lda.w MROW
  bne @start
  inc cont
@start:
  ldx #$02FE                    ; the status area is empty again
- stz PANEL,x
  dex
  dex
  bpl -
  sep #$20
  .ACCU 8
  lda cont
  ora start
  bne +
  ldx #'N'
  lda #1
  jsl FilmGo                    ; the beginning (Ys I: the sea; Ys II: Lilia)
+ rts
TxYs:
.IF BOOK == 2
  .db "YS II ANCIENT YS VANISHED", 0
.ELSE
  .db "YS I  ANCIENT YS VANISHED", 0
.ENDIF
TxCont:
  .db "CONTINUE", 0
TxNew:
  .db "NEW GAME", 0
TxSteps:
  .db "NPC STEPS  ", 0
TxOrig:
  .db "ORIGINAL", 0
TxCalm:
  .db "CALM    ", 0
  .ACCU 8

Main:
  lda lock                      ; TEST: only the original's logic, frame by frame (port/lock.lua)
  beq +
  jmp LockLoop
+ lda ready                     ; wait until the prepared frame is on screen
  beq +
  jsl SoundMore                 ; (the sound chip's data, until it has them all)
  bra Main
+
.IFDEF DRUMS                    ; a piece of the disc waits for its drums: the game waits as well, its picture is still black then. (With the game going on it took 1.6 s until the music came)
  lda.w STRNEW
  bne @asked
  lda #0                        ; (nothing begins: what begins later in this scene is not its first music any more, also when a script starts it by itself, as the last battle's)
  sta.l SONGA
  bra +
@asked:
  lda.l SONGA                   ; not in the middle of a scene (a boss begins): there it would be seen standing still. It goes on, with a little time for the set in every picture
  bne @wait
  jsl SoundMore
  jsl SoundMore
  bra +
@wait:
  lda.l DRCNT
.IF BOOK == 2
  ora.w SNDREQ
.ENDIF
  ora.w SNDLEFT
  ora.w SNDLEFT+1
  beq +
  jsl SoundMore
  bra Main
+
.ENDIF
- lda $4212
  and #1
  bne -
  rep #$20
  .ACCU 16
  lda pad
  sta padold
  lda $4218
  sta pad
  jsr Buttons
  lda.l BOOT+4                  ; (the tests' mark, port/nofilm.lua: never in a player's game)
  and #$00FF
  cmp #$A5
  bne +
  jsr TestJump
+
  jsr Pass
  lda redraw                    ; TEST: the logic was put somewhere else
  beq +
  stz redraw
.IF BOOK == 2
  jsr TestReveal
.ELSE
  jsl LoadScene
.ENDIF
+ lda mapw                      ; no scene yet
  beq @done
  lda loadn                     ; a scene was made in this pass: its map is complete
  cmp loaddn
  beq +
  sta loaddn
  jsr Place
  bra ++
+ jsr Place
  jsr Camera
  lda house
  bne @noscroll
  jsr Scroll
.IF BOOK == 2
  jsr UnseenStep
.ENDIF
@noscroll:
  jsr WinShow
++ jsr Sprites
@done:
  jsr Paint
  sep #$20                      ; little time left before the next picture? then the status area waits
  .ACCU 8
  lda $2137
  lda $213F
  lda $213D
  cmp #185
  rep #$20
  .ACCU 16
  bcs +
  jsr Values
  jsr Status
+ sep #$20
  .ACCU 8
  lda #1
  sta ready
  jmp Main

.ACCU 16
.DEFINE LATEWAS $7F6F90         ; how many pictures had been missed at the last step
.DEFINE SKYHOLD $7F6F92         ; not 0: so many more steps without the twinkling of the last fight's sky (SkyRow)
Pass:                           ; one pass of the original's main loop
.IF BOOK == 1
  lda late                      ; the last fight: with four fireballs behind something a step takes a few lines more than a picture has, and then only every other picture shows a new one.
  cmp.l LATEWAS                 ; The stars are 30 lines of it: after a missed picture they stand still for sixteen steps (44 steps a second on average before, 52 with eight)
  sta.l LATEWAS
  beq +
  lda #16
  bra ++
+ lda.l SKYHOLD
  beq +++
  dec a
++ sta.l SKYHOLD
+++
.ENDIF
  php
  phb
  phd
  lda #0
  tcd
  sep #$30
  .ACCU 8
  .INDEX 8
  lda #$7E
  pha
  plb
  jsl SongWait
  jsl RunLogic
PassDone:
  rep #$30
  .ACCU 16
  .INDEX 16
  pld
  plb
  plp
  rts

; --- the original waits for its next picture in the middle of its logic (the Life Drop of Ys II fills his life up like that; both games once when a menu closes): $2241 counts the pictures. Its loop would never end here,
; because our main loop counts them, and that comes only after the logic. So: if the count has not moved, one picture is made here - colours, status area, sound, buttons -, everything else stays as it is on the screen
WaitPic:                        ; JSL from the logic: 8-bit registers, direct page 0, data bank $7E; keeps X and Y
  .ACCU 8
  .INDEX 8
  php
- lda.w $2241
  cmp.w $4B12
  bne @on
  lda.l DPAGE+lock              ; (TEST: only the logic)
  bne @on
  phx
  phy
  phb
  phd
  rep #$30
  .ACCU 16
  .INDEX 16
  lda #DPAGE
  tcd
  sep #$20
  .ACCU 8
  lda #$80
  pha
  plb
  rep #$20
  .ACCU 16
  jsr Paint
  jsr Values
  jsr Status
  sep #$20
  .ACCU 8
  lda #1
  sta ready
-- lda ready
  beq +
  jsl SoundMore
  bra --
+
-- lda $4212
  and #1
  bne --
  rep #$20
  .ACCU 16
  lda pad
  sta padold
  lda $4218
  sta pad
  jsr Buttons                   ; (counts the picture)
  pld
  plb
  sep #$30
  .ACCU 8
  .INDEX 8
  ply
  plx
  bra -
@on:
  lda.w $2241
  sta.w $4B12
  plp
  rtl
  .ACCU 16
  .INDEX 16

; --- the buttons as the original's interrupt leaves them: 1 I, 2 II, 4 SELECT, 8 RUN, 16 up, 32 right, 64 down, 128 left
Buttons:
  ldx #0
  ldy #0
- lda pad
  and.l @snes,x
  beq +
  tya
  ora.l @pce,x
  tay
+ inx
  inx
  cpx #20
  bne -
  sep #$20
  .ACCU 8
  lda.l $7E2228
  eor #$FF
  sta tmp
  tya
  sta.l $7E2228
  and tmp
  sta.l $7E222D                 ; pressed just now
  ora.l $7E2C3D
  sta.l $7E2C3D
  lda.l $7E2241                 ; frame counters; the second one feeds the random numbers
  inc a
  sta.l $7E2241
  lda.l $7E2249
  inc a
  sta.l $7E2249
  rep #$20
  .ACCU 16
  lda padold                    ; L and R: Quick (options.asm)
  eor #$FFFF
  and pad
  and #$0030
  beq +
  ora #$1400
  sta.w QKEY
  rts
+ lda.w QKEY
  beq +
  sec
  sbc #$0100
  sta.w QKEY
  cmp #$0100
  bcs +
  stz.w QKEY
+ rts
@snes:
  .dw $0080, $8000, $0040, $4000, $2000, $1000, $0800, $0100, $0400, $0200
@pce:
  .dw 1, 2, 4, 2, 4, 8, 16, 32, 64, 128        ; (X opens the menu too)
.IF BOOK == 2
TestReveal:                     ; (the rooms that he can see: the game does it when it makes a scene)
  jsl LoadScene
  phb
  phd
  pea $7E7E
  plb
  plb
  pea $0000
  pld
  sep #$30
  .ACCU 8
  .INDEX 8
  jsl F81_7788                  ; his cell
  jsl Unseen
  rep #$30
  .ACCU 16
  .INDEX 16
  pld
  plb
  rts
.ENDIF
TestJump:                       ; TEST ONLY: L and R go to the previous and next scene
  lda padold
  eor #$FFFF
  and pad
  and #$0030
  beq @end
  ldx mapw
  beq @end
  tax                           ; only when he could walk through a door: no house, no window, no event (bits 3, 4 of $25)
  lda.l $7E003D
  and #$FF00                    ; ($3E)
  sta tmp
  lda.l $7E0025
  and #$0018
  ora tmp
  ora house
  bne @end
  txa
  bit #$0010
  bne @next
  lda scene
  bne +
  lda #SCNUM
+ dec a
  bra @jump
@next:
  lda scene
  inc a
  cmp #SCNUM
  bcc @jump
  lda #0
@jump:
  sep #$20
  .ACCU 8
  sta.l $7E006D
  lda #0
  sta.l $7E006E
  rep #$20
  .ACCU 16
  php
  phb
  phd
  lda #0
  tcd
  sep #$30
  .ACCU 8
  .INDEX 8
  lda #$7E
  pha
  plb
  jsl NewScene
  rep #$30
  .ACCU 16
  .INDEX 16
  pld
  plb
  plp
@end:
  rts

; --- where the logic has put the camera and Adol
Place:
  lda frozen
  beq +
  rts
+ phb
  pea $7E7E
  plb
  plb
  lda.w $0063                   ; its camera in dots
  asl a
  asl a
  asl a
  sta pcx
  lda.w $2C37
  and #7
  ora pcx
  sta pcx
  lda.w $0065
  asl a
  asl a
  asl a
  sta pcy
  lda.w $2C39
  and #7
  ora pcy
  sta pcy
  lda.w $0076                   ; Adol's actor
  and #$00FF
  cmp #$0040
  bcs @end
  tax
  jsr ActorAt
  lda ax
  clc
  adc pcx
  sta adx
  lda ay
  clc
  adc pcy
  sec
  sbc #16
  sta ady
  lda.w $0071
  sta acx
  lda.w $0073
  sta acy
@end:
  plb
  rts
ActorAt:                        ; X = actor -> ax, ay = its place on the original's screen
  lda.w $2FB7,x
  and #$FF00
  sta ax
  lda.w $2F78,x
  and #$00FF
  tsb ax
  lda.w $3037,x
  and #$FF00
  sta ay
  lda.w $2FF8,x
  and #$00FF
  tsb ay
  rts

; --- what the status area shows
SaveShown:                      ; called by the logic: a saved game was unpacked into the memory for a moment
  .ACCU 8
  .INDEX 8
  php
  phb
  phd
  rep #$30
  .ACCU 16
  .INDEX 16
  lda #DPAGE
  tcd
  stz preview
  jsr Values
  lda.l $7E0000+PREVQ
  and #$00FF
  cmp #5
  bne +
  inc preview
+ pld
  plb
  plp
  rtl
  .ACCU 16
  .INDEX 16
Values:
  lda preview
  beq +
  rts
+ phb
  pea $7E7E
  plb
  plb
  lda.w $2C45
  and #$00FF
  inc a                         ; (its first level is 0; its own STATUS adds one too)
  sta lv
  lda.w $2C43
.IF BOOK == 2
  and #$00FF                    ; (magic power lies right behind)
.ENDIF
  sta hp
  lda.w $2C48
.IF BOOK == 2
  and #$00FF
.ENDIF
  sta hpmax
  lda.w $2ABB
  sta expl
  lda.w $2ABD
  and #$00FF
  sta exph
  lda.w $2C4A
  sta nextl
  lda.w $2C4C
  and #$00FF
  sta nexth
  lda.w $2C41
  sta gold
  lda.w $2C46
  and #$00FF
  sta strg
  lda.w $2C47
  and #$00FF
  sta defn
  lda.w $2C71
  and #$00FF
  sta eqsw
  lda.w $2C72
  and #$00FF
  sta eqsh
  lda.w $2C73
  and #$00FF
  sta eqar
  lda.w $2C74
  and #$00FF
  sta eqri
  lda.w $2C75
  and #$00FF
  sta eqit
  plb
  rts

; --- colours: when the original asks for them ($221F), all sets in use are converted
Paint:
  sep #$20
  .ACCU 8
  lda.l $7E221F
  beq @end
  lda #0
  sta.l $7E221F
  rep #$20
  .ACCU 16
  ldx #0                        ; the six sets of the map
- phx
  txa
  xba                           ; set * 32
  lsr a
  lsr a
  lsr a
  tay
  cmp #5*32
  bne +
  lda.w DARK                    ; the dark mines: the original's set 14 instead of 5
  beq +
  lda #14*32
  bra ++
+
.IF BOOK == 2
  txa
  asl a
  tax
  lda.w USET,x
.ELSE
  tya
.ENDIF
++ tax
  jsr Convert
  plx
  inx
  cpx #6
  bne -
  ldx #0                        ; the sprites' sets
- lda SPALP,x
  and #$00FF
  cmp #$00FF
  beq +
  phx
  jsr SpriteSet
  plx
+ inx
  cpx #8
  bne -
  lda.l CGPREV                  ; colour 0 lies behind the status area too, where it stays black: the field's goes its own way (BACK)
  and #$01FF
  asl a
  tax
  lda.l COLTAB,x
  sta.l CGBUF+192
  lda #0
  sta.l CGBUF
@end:
  rep #$20
  rts
SpriteSet:                      ; X = our set, A = the original's sprite set, or 16 + one of its map sets (icons)
.IF BOOK == 2
  pha
  lda scene
  cmp #JSCENE
  bne +
  lda 1,s
  cmp #1
  bne ++
  lda.l $7E3E40+3*2             ; set 2's colours to places that nobody uses in set 1 (JOIN1)
  sta.l $7E3E20+1*2
  lda.l $7E3E40+6*2
  sta.l $7E3E20+9*2
  lda.l $7E3E40+12*2
  sta.l $7E3E20+12*2
  lda.l $7E3E40+14*2
  sta.l $7E3E20+14*2
  bra +
++ cmp #6
  bne +
  lda.l $7E3E00+5*2             ; set 0's to set 6 (JOIN2)
  sta.l $7E3EC0+1*2
  lda.l $7E3E00+7*2
  sta.l $7E3EC0+4*2
  lda.l $7E3E00+8*2
  sta.l $7E3EC0+5*2
  lda.l $7E3E00+10*2
  sta.l $7E3EC0+10*2
  lda.l $7E3E00+13*2
  sta.l $7E3EC0+13*2
  lda.l $7E3E00+14*2
  sta.l $7E3EC0+15*2
+ pla
.ENDIF
  eor #$0010
  xba
  lsr a
  lsr a
  lsr a
  pha
  txa
  xba
  lsr a
  lsr a
  lsr a
  ora #$0100
  tay
  plx
.IF BOOK == 2
  jsr Convert
  cpx #$001B*32+32              ; the cursor's set, $0B
  bne +
  lda.w SPALP
  and #$00FF
  cmp #16
  bcc +
  cmp #32
  bcs +
  lda #0                        ; with a menu's icons it is the set of the black covers too: he uses neither colour 1 nor 15
  tyx
  sta.l CGBUF-32+1*2,x
  sta.l CGBUF-32+15*2,x
  lda #$FFFF                    ; not as Convert left them: next time anew
  sta.l CGPREV-32+1*2,x
  sta.l CGPREV-32+15*2,x
+ rts
.ENDIF
Convert:                        ; 16 colours from $3C00+X to CGBUF+Y. X and Y go on by 32. Most are as they were (a boss's flame turns a few in every step): then only a look
  phb
  pea $7F7F
  plb
  plb
.REPT 16 INDEX I
  lda.l $7E3C00+I*2,x
  cmp.w (CGPREV&$FFFF)+I*2,y
  beq +
  sta.w (CGPREV&$FFFF)+I*2,y
  and #$01FF
  asl a
  phx
  tax
  lda.l COLTAB,x
  plx
  sta.w (CGBUF&$FFFF)+I*2,y
+
.ENDR
  plb
  txa
  clc
  adc #32
  tax
  tya
  adc #32
  tay
  lda #1
  sta cgnew
  rts

LockLoop:                       ; the test script compares the memory here
  sep #$30
  .ACCU 8
  .INDEX 8
  pea $0000
  pld
  lda #$7E
  pha
  plb
- jsl RunLogic
LockDone:
  bra -
  .INDEX 16

.ACCU 16
; --- what is on in each part of the screen: border, field, border and status area
BackTable:                      ; lines, colour number (written twice), colour
  .db FIELDTOP, 0, 0, 0, 0, 127, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0
Parts:
  .db FIELDTOP, $02, 127, $11, 1, $11, 1, $02, 0
PartsHouse:
  .db FIELDTOP, $02, 127, $15, 1, $15, 1, $02, 0
; screen line 160 on: a line of text every 10 dots, the enemy a little lower (map lines 1, 3, 5, 7-8, 10)
Spread:
  .db 127, $FF, $FF, 33, $FF, $FF, 10, 5, 0, 10, 11, 0, 10, 17, 0, 20, 23, 0, 1, 27, 0, 0

; --- the status area: one line per frame, in turn
.DEFINE STCOPY $7F6F50          ; what the status area shows at the moment, in the order of StList (64 bytes)
Status:                         ; one quarter of it in every step, and only if something of it has changed (to draw it took 50 to 150 lines of a picture)
  lda prow
  inc a
  sta prow
  and #3
  asl a
  tax
  lda prow
  and #$3C
  beq @draw                     ; (all of it once in 64 steps, whatever happened)
  stz tmp
  phx
  phb
  sep #$20
  .ACCU 8
  lda #$7E
  pha
  plb
  rep #$20
  .ACCU 16
  lda.l StFrom,x
  tax
- lda.l StList,x
  beq @seen
  bmi @byte
  tay
  lda.w $0000,y
  bra @have
@byte:
  and #$7FFF
  tay
  lda.w $0000,y
  and #$00FF
@have:
  cmp.l STCOPY,x
  beq +
  sta.l STCOPY,x
  inc tmp
+ inx
  inx
  bra -
@seen:
  plb
  plx
  lda tmp
  bne @draw
  rts
@draw:
  jmp (@lines,x)
@lines:
  .dw @place, @life, @points, @gear

@place:                         ; where he is, gold
  lda #1*64+2
  sta pout
  lda #CYAN
  sta pset
  lda mapw                      ; no scene yet
  beq @noname
  lda scene
  asl a
  asl a
  asl a
  asl a
  tax
  ldy #16
- lda.l NAMES,x
  and #$00FF
  jsr Char
  inx
  dey
  bne -
@noname:
  lda #1*64+40
  sta pout
  lda #YELLOW
  jsr ValueSet
  ldx #TxGold
  jsr Text
  lda gold
  sta numl
  stz numh
  ldy #5
  jmp Number

@life:                          ; level, HP
  lda #3*64+2
  sta pout
  lda #GREEN
  sta pset
  ldx #TxLv
  jsr Text
  lda lv
  sta numl
  stz numh
  ldy #2
  jsr Number
  lda #3*64+14
  sta pout
  lda #WHITE
  jsr ValueSet
  ldx #TxHp
  jsr Text
  lda hp
  sta numl
  stz numh
  ldy #3
  jsr Number
  ldx #TxOf
  jsr Text
  lda hpmax
  sta numl
  stz numh
  ldy #3
  jsr Number
  lda #3*64+36
  sta pout
  stz pset
  lda hp
  sta numl
  lda hpmax
  sta numh
  jmp Bar

@points:                        ; experience, strength, defence
  lda #5*64+2
  sta pout
  lda #WHITE
  jsr ValueSet
  ldx #TxExp
  jsr Text
  lda expl
  sta numl
  lda exph
  sta numh
  ldy #5
  jsr Number
  lda #5*64+24
  sta pout
  ldx #TxNext
  jsr Text
  lda nextl
  sec
  sbc expl
  sta numl
  lda nexth
  sbc exph
  sta numh
  bcs +                         ; (nothing above the highest level)
  stz numl
  stz numh
+ 
  ldy #5
  jsr Number
  lda #7*64+2
  sta pout
  lda #ORANGE
  sta pset
  ldx #TxStr
  jsr Text
  lda strg
  sta numl
  stz numh
  ldy #3
  jsr Number
  lda #7*64+18
  sta pout
  ldx #TxDef
  jsr Text
  lda defn
  sta numl
  stz numh
  ldy #3
.IF BOOK == 2
  jsr Number
  lda #8*64+2                   ; magic, right below
  sta pout
  lda #CYAN
  jsr ValueSet
  ldx #TxMp
  jsr Text
  lda.l $7E2C44
  and #$00FF
  sta numl
  stz numh
  ldy #3
  jsr Number
  ldx #TxOf
  jsr Text
  lda.l $7E2C49
  and #$00FF
  sta numl
  stz numh
  ldy #3
.ENDIF
  jmp Number

@gear:                          ; pictures of what he carries, the enemy
  ldx #0
- lda eqsw,x
  jsr Picture
  inx
  inx
  cpx #10
  bne -
  lda.l $7E0025                 ; dead: the original waits for START
  and #1
  beq +
  lda #10*64+2
  sta pout
  lda #ORANGE
  sta pset
  ldx #TxOver
  jmp Text
+ lda ehpmax
  bne @enemy
  ldx #60
- stz PANEL+10*64,x
  dex
  dex
  bpl -
  rts
@enemy:
  lda #10*64+2
  sta pout
  lda #MAGENTA
  sta pset
  ldx #TxEnemy
  jsr Text
  lda #10*64+18
  sta pout
  lda #WHITE
  sta pset
  ldx #TxHp
  jsr Text
  lda ehp
  sta numl
  stz numh
  ldy #3
  jsr Number
  lda #10*64+36
  sta pout
  lda #18                       ; second colour pair
  sta pset
  lda ehp
  sta numl
  lda ehpmax
  sta numh
  jmp Bar

StFrom:                         ; per quarter: where its values begin in StList
  .dw StPlace-StList, StLife-StList, StPoints-StList, StGear-StList
StList:                         ; places in bank $7E (+ $8000: a byte)
StPlace:
  .dw DPAGE+mapw, DPAGE+scene, DPAGE+gold, DPAGE+preview, 0
StLife:
  .dw DPAGE+lv, DPAGE+hp, DPAGE+hpmax, DPAGE+preview, 0
StPoints:
  .dw DPAGE+expl, DPAGE+exph, DPAGE+nextl, DPAGE+nexth, DPAGE+strg, DPAGE+defn, DPAGE+preview
.IF BOOK == 2
  .dw $2C44+$8000, $2C49+$8000
.ENDIF
  .dw 0
StGear:
  .dw DPAGE+eqsw, DPAGE+eqsh, DPAGE+eqar, DPAGE+eqri, DPAGE+eqit, DPAGE+itnow, DPAGE+itnew, $8025, DPAGE+ehpmax, DPAGE+ehp, 0
TxGold:
  .db "GOLD ", 0
TxLv:
  .db "LV ", 0
TxHp:
  .db "HP ", 0
.IF BOOK == 2
TxMp:
  .db "MP ", 0
.ENDIF
TxOf:
  .db "/", 0
TxExp:
  .db "EXP ", 0
TxNext:
  .db "NEXT ", 0
TxStr:
  .db "STR ", 0
TxDef:
  .db "DEF ", 0
TxOver:
  .db "   GAME OVER    PRESS START   ", 0
TxEnemy:
  .db "ENEMY", 0

ValueSet:                       ; A = colour set for values; those of a saved game are green, as in the original
  ldx preview
  beq +
  lda #GREEN
+ sta pset
  rts
Text:                           ; X = text
- lda.w $0000,x
  and #$00FF
  beq +
  jsr Char
  inx
  bra -
+ rts
Char:                           ; A = letter; keeps X and Y
  phx
  sec
  sbc #32
  asl a
  clc
  adc pset
  tax
  lda.l TXT,x
  ldx pout
  sta PANEL,x
  inx
  inx
  stx pout
  plx
  rts
Number:                         ; numh:numl with Y digits (at most 99999)
  sty tmp
  lda #5
  sec
  sbc tmp
  asl a
  tax
@digit:
  stz tmp
- lda numl
  sec
  sbc.w Powers,x
  tay
  lda numh
  sbc #0
  bcc +
  sta numh
  sty numl
  inc tmp
  bra -
+ lda tmp
  ora #$0030
  jsr Char
  inx
  inx
  cpx #10
  bne @digit
  rts
Powers:
  .dw 10000, 1000, 100, 10, 1
Bar:                            ; numl of numh (both up to 255), 88 dots long
  sep #$20
  .ACCU 8
  lda numl
  sta $4202
  lda #88
  sta $4203
  nop
  nop
  nop
  nop
  ldx $4216
  stx $4204
  lda numh
  sta $4206
  nop
  nop
  nop
  nop
  nop
  nop
  nop
  nop
  rep #$20
  .ACCU 16
  lda $4214
  sta barn
  lda.l BARS+36
  jsr @put
  ldy #11
- lda barn
  cmp #8
  bcc +
  lda #8
+ sta tmp
  lda barn
  sec
  sbc tmp
  sta barn
  lda tmp
  asl a
  clc
  adc pset
  tax
  lda.l BARS,x
  jsr @put
  dey
  bne -
  lda.l BARS+38
@put:
  ldx pout
  sta PANEL,x
  inx
  inx
  stx pout
  rts
Picture:                        ; A = piece (255 = none), X = 0, 2, 4, 6, 8: sword, shield, armour, ring, item; keeps X
  phx
  cmp #255
  bne +
  txa
  asl a
  clc
  adc 1,s
  tax
  lda #0
  sta PANEL+7*64+34,x
  sta PANEL+7*64+36,x
  sta PANEL+8*64+34,x
  sta PANEL+8*64+36,x
  plx
  rts
+ cpx #8
  bne @gear
  sec
  sbc #THING1                   ; (never less: what is before are swords, shields, armours, rings or magic)
  bcc @none
  cmp #THINGS-THING1
  bcs @none
  sta tmp
  lda eqit
  cmp itnow
  beq +
  sta itnow
  lda tmp
  xba                           ; 128 bytes each
  lsr a
  clc
  adc #ITPICS
  sta itnew
+ lda tmp
  asl a
  asl a
  asl a
  tax
  lda.l ITEMS,x
  sta PANEL+7*64+58
  lda.l ITEMS+2,x
  sta PANEL+7*64+60
  lda.l ITEMS+4,x
  sta PANEL+8*64+58
  lda.l ITEMS+6,x
  sta PANEL+8*64+60
@none:
  plx
  rts
@gear:
  asl a                         ; 5 pieces of each kind, 4 tiles each
  asl a
  sta tmp
  txa                           ; kind * 20 = X * 10
  asl a
.IF BOOK == 2                    ; 6 pieces: kind * 24
  asl a
  sta tmp2
  asl a
.ELSE
  sta tmp2
  asl a
  asl a
.ENDIF
  clc
  adc tmp2
  adc tmp
  adc.l ICON
  sta tmp
  txa
  asl a
  clc
  adc 1,s
  tax
  lda tmp
  sta PANEL+7*64+34,x
  inc a
  sta PANEL+7*64+36,x
  inc a
  sta PANEL+8*64+34,x
  inc a
  sta PANEL+8*64+36,x
  plx
  rts

.ACCU 8
; --- X = VRAM address, A:Y = source, then Go with X = size
SrcVram:
  stx $2116
  sty $4302
  sta $4304
  lda #$01
  sta $4300
  lda #$18
  sta $4301
  rts
Go:
  stx $4305
  lda #1
  sta $420B
  rts
Colours:                        ; A:Y = source, X = size, $2121 is set
  sty $4302
  sta $4304
  stz $4300
  lda #$22
  sta $4301
  bra Go

.ACCU 16
; --- the map of scene $6D; called by the logic (SceneMap), the field is dark
LoadScene:
  .ACCU 8
  .INDEX 8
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
  inc loadn
  jsl WinClear
  stz.w DISON
  stz.w DARK
  stz.w SKY
  sep #$20
  .ACCU 8
  stz.w ROWN                    ; the rows of the map are the ROM's again
  rep #$20
  .ACCU 16
  lda #2                        ; loading: the interrupt has nothing to do
  sta phase
  lda.l $7E006D
  and #$00FF
  sta scene
  asl a
  asl a
  asl a
  asl a
  asl a
  tax
  lda.l SCENES,x
  sta tmp
  lda.l SCENES+2,x
  sta tmp2
  lda.l SCENES+4,x
  sta mapw
  asl a
  asl a
  asl a
  sta mapwd
  lda.l SCENES+6,x
  sta maph
  asl a
  asl a
  asl a
  sta maphd
  lda.l SCENES+8,x
  sta outside
  lda.l SCENES+10,x
  sta ring
  lda.l SCENES+12,x
  sta tseto
  lda.l SCENES+14,x
  sta tsetb
  ; address of every row, from the map's list (3 bytes each: tools/conv_ys1.py). Rows that are alike lie in the ROM only once
  ldx #0
  ldy #0
  lda maph
  sta cnt
- lda [tmp],y
  sta ROWLO,x
  iny
  iny
  lda [tmp],y
  and #$00FF
  sta ROWBK,x
  iny
  inx
  inx
  dec cnt
  bne -
  jsr StoryRows
  stz.w PORTR
  stz.w PCAM
.IF BOOK == 2
  stz.w TQE                     ; the tiles come new
  stz.w TQN
  stz.w WQN
.ENDIF
  sep #$20                      ; tables of the tile set
  .ACCU 8
  ldx #CELLW
  stx $2181
  stz $2183
  stz $4300
  lda #$80
  sta $4301
  rep #$20
  .ACCU 16
  lda tseto
  clc
  adc #$2000
  sta $4302
  sep #$20
  .ACCU 8
  lda tsetb
  sta $4304
  ldx #$0B00
  jsr Go
  rep #$20
  .ACCU 16
.IF BOOK == 2
  lda tseto                     ; which of the original's colour sets ours are
  clc
  adc #$2C00
  sta ptr
  lda tsetb
  sta ptrb
  ldy #10
- lda [ptr],y
  sta.w USET,y
  dey
  dey
  bpl -
  jsr UnseenNew
  jsr SkyNew
.ENDIF
  jsr Place
  jsr Camera
  jsr CameraCell
  stx cellx
  sty celly
  sty ty                        ; the cells in view
  lda #17
  sta barn
@line:
  ldx cellx
  stx tx
  lda #33
  sta cnt
@cell:
  jsr CellAddr
  asl a
  sta mdst
  jsr CellWord
  ldx mdst
  sta.l MAPBUF,x
  inc tx
  dec cnt
  bne @cell
  inc ty
  dec barn
  bne @line
  stz qlen
  jsr Upload
  lda #15
  sta bright
  stz phase
  pld
  plb
  plp
  rtl

StoryRows:                      ; blocks of the map that depend on the story: whole rows with the other block lie ready in the ROM (tools/conv_ys1.py), only the rows' addresses change
  lda scene
  asl a
  asl a
  asl a
  asl a
  asl a
  tax
  lda.l SCENES+22,x
  beq @end
  sta cnt
  lda.l SCENES+20,x
  tax
@record:
  lda.l SCBANK+0,x       ; is the flag set, and the second one?
  tay
  lda.l SCBANK+2,x
  jsr @set
  bne @next
  lda.l SCBANK+4,x
  tay
  lda.l SCBANK+6,x
  jsr @set
  bne @next
  lda.l SCBANK+10,x
  sta tmp
  lda.l SCBANK+12,x
  sta tmp2
  phx
  lda.l SCBANK+8,x       ; first row * 2
  tax
  ldy #0
- lda [tmp],y                   ; the list of its 16 rows
  sta.w ROWLO,x
  iny
  iny
  lda [tmp],y
  and #$00FF
  sta.w ROWBK,x
  iny
  inx
  inx
  cpy #48
  bne -
  plx
@next:
  txa
  clc
  adc #16
  tax
  dec cnt
  bne @record
@end:
  rts
@set:                           ; bits A of the byte Y in bank $7E: all set? then Z
  sta uptmp
  phx
  tyx
  lda.l $7E0000,x
  plx
  and uptmp
  cmp uptmp
  rts

Dark:                           ; switches the field off and waits for its first lines; leaves with 8-bit A
  sep #$20
  .ACCU 8
- lda $4212
  bpl -
  lda #$80
  sta FADE+3
  sta FADE+5
- lda $4212
  bmi -
- lda $2137
  lda $213F
  lda $213D
  cmp #FIELDTOP+3
  bcc -
  lda #$80
  sta $2115
  rts
  .ACCU 16
; --- tiles and map of a new scene go to the video memory while the screen draws the dark field:
; there the picture is switched off (HDMA), so the border and the status area never flicker
Upload:
  stz house
  jsr Dark
  .ACCU 8
  ldx #$2000
  ldy tseto
  lda tsetb
  jsr SrcVram
  ldx #$2000
  jsr Go
  ldx #$0000
  ldy #MAPBUF&$FFFF
  lda #$7F
  jsr SrcVram
  ldx #$2000
  jsr Go
.IF BOOK == 2
  jsr SkyTiles
.ENDIF
  lda $2137
  lda $213F
  lda $213D
  sta vend
  stz vend+1
  rep #$20
  .ACCU 16
  rts

; --- the tile of cell tx,ty; carry = outside the map
TileAt:
  lda ty
  cmp maph
  bcs @out
  asl a
  tax
  lda ROWLO,x
  sta ptr
  lda ROWBK,x
  sta ptrb
  lda tx
  ldx ring
  beq +
  and #$00FF
+ cmp mapw
  bcs @out
  tay
  lda [ptr],y
  and #$00FF
  clc
@out:
  rts
; --- the original's camera: it lets him move a little before it follows. Its field is 288 dots wide, ours the middle 256 of
; it; near the edges of the map ours moves on, so that he stays in view (112 to 144 dots from the left) up to the last dot
Camera:
  lda house                     ; a house: the original's columns 2-33 (HouseShow puts others there)
  beq +
  lda pcx
  clc
  adc #16
  sta camx
  lda pcy
  sta camy
  rts
+ lda pcx
  clc
  adc #16
  ldx ring
  beq @edges
  and #$07FF
  sta camx
  jmp @y
@edges:
  sta camx
  lda adx
  sec
  sbc #112
  cmp camx
  bpl +
  sta camx
+ lda adx
  sec
  sbc #144
  cmp camx
  bmi +
  sta camx
+ lda pcx                       ; never beyond what the original shows (288 dots from 16 on): in some fights its view stands still while he walks
  clc
  adc #16
  cmp camx
  bmi +
  sta camx
+ lda pcx
  clc
  adc #48
  cmp camx
  bpl +
  sta camx
+ lda camx
  bpl +
  lda #0
+ sta camx
  lda mapwd
  sec
  sbc #256
  cmp camx
  bcs +
  sta camx
+ lda.w PORTR
  and #$00FF
  beq @back
  cmp #4
  bne +
  lda pcx                       ; game over: its box is the whole field. Our view may stand aside near the edge of a map; now it goes to the middle at once
  clc
  adc #16
  sta camx
  stz.w PCAM
  bra @y
+ cmp #1                        ; the original shows 288 dots, we 256: portrait (128 dots) and text window (dots 128-279, mirrored 8-159) side by side, as there; only the hair at the
  beq +                         ; outer edge is cut off. (With the whole portrait in view the window came to lie on the face's side of it: found by the maintainer)
  cmp #2
  beq +++
  lda #32                       ; 3 (the end of Ys II): on the right and nothing but the voice: all of it
  bra ++
+++ lda #8
  bra ++
+ lda #24
++ clc
  adc #16
  adc pcx
  sta tmp
  lda.w PCAM
  bne @glide
  lda camx
  bra @glide
@back:
  lda.w PCAM
  beq @y
  ldx camx
  stx tmp
  cmp camx
  bne @glide
  stz.w PCAM
  bra @y
@glide:                         ; two dots per picture
  cmp tmp
  beq @there
  bcc +
  dec a
  cmp tmp
  beq @there
  dec a
  bra @there
+ inc a
  cmp tmp
  beq @there
  inc a
@there:
  sta.w PCAM
  sta camx
@y:
  lda pcy
  bpl +
  lda #0
+ sta camy
  lda maphd
  sec
  sbc #128
  cmp camy
  bcs +
  sta camy
+ rts
CameraCell:                     ; X,Y = camera in cells
  lda camy
  lsr a
  lsr a
  lsr a
  tay
  lda camx
  lsr a
  lsr a
  lsr a
  tax
  rts

; --- queue the column and/or row of cells that comes into view
Scroll:                         ; (the light may have put cells into the queue already; the interrupt empties it)
  jsr CameraCell
  stx tmp2
  cpy celly
  beq @x
  tya
  sec
  sbc celly
  sty celly
  cmp #1
  bne @up
  tya
  clc
  adc #16                       ; moved down: the row at the bottom
  tay
@up:
  sty ty
  stx tx
  lda #33
  sta cnt
- jsr QueueCell
  inc tx
  dec cnt
  bne -
@x:
  lda tmp2
  sec
  sbc cellx
  beq @end
  ldx tmp2
  stx cellx
  and #$00FF                    ; (from 255 to 0 on a ring is also to the right)
  cmp #1
  bne @left
  txa
  clc
  adc #32                       ; moved right: the column at the right
  tax
@left:
  stx tx
  lda celly
  sta ty
  lda #17
  sta cnt
- jsr QueueCell
  inc ty
  dec cnt
  bne -
@end:
  rts

QueueCell:
  lda qlen
  cmp #128*4
  bcc +
  rts
+ jsr CellAddr
  ldx qlen
  sta.l QUEUE,x
  lda.w SKY
  bne @sky
@map:
  jsr CellWord
@word:
  ldx qlen
  sta.l QUEUE+2,x
  txa
  clc
  adc #4
  sta qlen
  rts
@sky:                           ; the last fight: the sky lies over the map (window.asm)
  lda tx
  sec
  sbc.l $7E0063
  cmp #48
  bcs @map
  asl a
  sta tmp2
  lda ty
  sec
  sbc.l $7E0065
  cmp #WROWS
  bcs @map
  xba
  lsr a
  ora tmp2
  tax
  lda.l WMAP,x
  beq @map
  jsr WinTile
  bra @word
CellAddr:                       ; A = place of cell tx,ty in the map memory
  lda ty
  and #$001F
  asl a
  asl a
  asl a
  asl a
  asl a
  sta tmp
  lda tx
  and #$001F
  tsb tmp
  lda tx
  and #$0020
  asl a
  asl a
  asl a
  asl a
  asl a
  tsb tmp
  lda ty
  and #$0020
  asl a
  asl a
  asl a
  asl a
  asl a
  asl a
  ora tmp
  rts
CellWord:                       ; A = its map word
  jsr TileAt
  bcc +
  lda #$0100                    ; nothing outside the map
  rts
+
.IF BOOK == 2
  ldx.w UON                     ; rooms he has not reached (unseen.asm)
  beq +
  jmp UnseenWord
+ ldx.w SKYON
  beq +
  cmp #0
  bne +
  jmp SkyCell
+
.ENDIF
  ldx.w DARK
  bne @dark
  asl a
  tax
  lda CELLW,x
  rts
@dark:
  cmp.w DARKT
  bcc @plain
  pha                           ; is it in the light?
  lda ty
  sec
  sbc.w LIY
  cmp #12
  bcs @far
  ldx.w LIP
  jsr LightRow
  bcs @far
  adc.w LIX                     ; first lit column
  cmp tx
  beq +
  bcs @far
+ txa
  clc
  adc.w LIX                     ; last one
  cmp tx
  bcc @far
  pla
@plain:
  asl a
  tax
  lda CELLW,x
  rts
@far:
  pla
  asl a
  tax
  lda CELLW,x
  and #$E3FF
  ora #$1400
  rts
LightRow:                       ; row A (0-11) of shape X -> A, X = first and last lit column, carry clear; carry set: none
  sta.w LITMP                   ; (shape * 12 + row) * 2
  txa
  asl a
  adc.w LITMP
  sta.w LITMP                   ; row + 2 * shape
  txa
  asl a
  sta.w LITM2
  asl a
  asl a
  adc.w LITM2                 ; 10 * shape
  adc.w LITMP
  asl a
  tax
  lda.l LightRows,x
  bmi @none
  pha
  xba
  and #$00FF
  tax
  pla
  and #$00FF
  clc
  rts
@none:
  sec
  rts
LightRows:                      ; stretched down, up, right, left; the circle itself: first and last column, 255 = none
  .db 255,255, 3,8, 2,9, 1,10, 1,10, 1,10, 1,10, 1,10, 1,10, 1,10, 2,9, 3,8
  .db 3,8, 2,9, 1,10, 1,10, 1,10, 1,10, 1,10, 1,10, 1,10, 2,9, 3,8, 255,255
  .db 255,255, 3,9, 2,10, 1,11, 1,11, 1,11, 1,11, 1,11, 1,11, 2,10, 3,9, 255,255
  .db 255,255, 2,8, 1,9, 0,10, 0,10, 0,10, 0,10, 0,10, 0,10, 1,9, 2,8, 255,255
  .db 255,255, 3,8, 2,9, 1,10, 1,10, 1,10, 1,10, 1,10, 1,10, 2,9, 3,8, 255,255

DarkRow:                        ; from the masks: row DCY of the map -> DSF, DSL = its first and last lit column
  lda.w DCY
  sec
  sbc.w LIY
  cmp #12
  bcs @none
  ldx.w LIP
  jsr LightRow
  bcs @none
  adc.w LIX
  sta.w DSF
  txa
  clc
  adc.w LIX
  sta.w DSL
  rtl
@none:
  lda #$4000
  sta.w DSF
  lda #$C000
  sta.w DSL
  rtl
DarkCell:                       ; from the masks (native.asm), 16 bits, direct page 0: tile A of the cell DCX, DCY -> with colour set 14 if it is dark
  cmp.w DARKT
  bcc @lit
  pha
  lda.w DCY
  sec
  sbc.w LIY
  cmp #12
  bcs @dark
  ldx.w LIP
  jsr LightRow
  bcs @dark
  adc.w LIX
  dec a
  cmp.w DCX
  bpl @dark
  txa
  clc
  adc.w LIX
  cmp.w DCX
  bmi @dark
  pla
@lit:
  rtl
@dark:
  pla
  ora #$E000
  rtl
Light:                          ; from the area of the mines: A = shape; $3A, $3B = where he is, seen from the camera
  .ACCU 8
  .INDEX 8
  php
  phb
  phd
  rep #$30
  .ACCU 16
  .INDEX 16
  and #$00FF
  pha
  lda #DPAGE
  tcd
  lda.w LIX
  sta.w LOX
  lda.w LIY
  sta.w LOY
  lda.w LIP
  sta.w LOP
  pla
  sta.w LIP
  lda.l $7E003A
  and #$00FF
  eor #$0080
  sec
  sbc #$0080+5
  clc
  adc.l $7E0063
  sta.w LIX
  lda.l $7E003B
  and #$00FF
  eor #$0080
  sec
  sbc #$0080+6
  clc
  adc.l $7E0065
  sta.w LIY
  lda.w DARK
  bne @move
  inc.w DARK                    ; it gets dark: the whole picture again, and the colours
  lda scene
  sec
  sbc #6
  tax
  lda.l $7E0000+$F102,x        ; (the area's table: first tile that can be dark, for scenes 6 to 9)
  and #$00FF
  sta.w DARKT
  sep #$20
  .ACCU 8
  ldx #WROWS-1
- stz.w WX0,x
  lda #40
  sta.w WX1,x
  dex
  bpl -
  lda #1
  sta.w WANY
  lda #2
  sta.l $7E221F
  rep #$20
  .ACCU 16
  jmp @done
@move:                          ; only the cells that change: between the old and the new edge on the left and on the right
  lda.w LIY
  cmp.w LOY
  bmi +
  lda.w LOY
+ sta.w LIROW
  clc
  adc #12
  sta.w LIEND
  lda.w LIY
  cmp.w LOY
  beq @row
  inc.w LIEND                   ; (he moves by one cell)
@row:
  lda.w LIP                     ; places in LightRows: 24 bytes per shape
  asl a
  adc.w LIP
  asl a
  asl a
  asl a
  sta.w LINP
  lda.w LOP
  asl a
  adc.w LOP
  asl a
  asl a
  asl a
  sta.w LIOP
  bra @rowl
@nonew:                         ; no light in this row: from column 6 to 5
  lda.w LIX
  clc
  adc #6
  sta.w LIF
  dec a
  sta.w LIT
  bra @old
@noold:
  lda.w LOX
  clc
  adc #6
  sta.w LOF
  dec a
  sta.w LOT
  jmp @edges
@rowl:
  lda.w LIROW
  sta ty
  sec
  sbc.w LIY
  cmp #12
  bcs @nonew
  asl a
  adc.w LINP
  tax
  lda.l LightRows,x
  bmi @nonew
  sta.w LITMP
  and #$00FF
  clc
  adc.w LIX
  sta.w LIF
  lda.w LITMP
  xba
  and #$00FF
  clc
  adc.w LIX
  sta.w LIT
@old:
  lda ty
  sec
  sbc.w LOY
  cmp #12
  bcs @noold
  asl a
  adc.w LIOP
  tax
  lda.l LightRows,x
  bmi @noold
  sta.w LITMP
  and #$00FF
  clc
  adc.w LOX
  sta.w LOF
  lda.w LITMP
  xba
  and #$00FF
  clc
  adc.w LOX
  sta.w LOT
@edges:
  stz.w LIADR
  lda.w LIF                     ; left: from the smaller first column to before the larger one
  ldy.w LOF
  cmp.w LOF
  beq +
  jsr @order
  jsr @cells
+ lda.w LIT                     ; right: after the smaller last column to the larger one
  ldy.w LOT
  cmp.w LOT
  beq +
  jsr @order
  inc tx
  iny
  jsr @cells
+ inc.w LIROW
  lda.w LIROW
  cmp.w LIEND
  beq @done
  jmp @rowl
@done:
  sep #$20
  .ACCU 8
  lda.l $7E003A                 ; as the original leaves them
  sec
  sbc #5
  sta.l $7E003A
  lda.l $7E003B
  clc
  adc #6
  sta.l $7E003B
  rep #$20
  .ACCU 16
  pld
  plb
  plp
  rtl
@order:                         ; A, Y -> tx = the smaller, Y = the larger
  sty tmp
  cmp tmp
  bmi +
  ldy tmp
  pha
  tya
  ply
+ sta tx
  rts
@cells:                         ; cells tx to before Y: into the queue (as QueueCell, but the row is looked up once; these maps are no rings)
  sty.w LICOL
  lda.w LIADR
  bpl +
  rts                           ; outside the map
+ bne @cell
  lda ty
  cmp maph
  bcc +
  lda #$8000                    ; the row lies outside the map
  sta.w LIADR
  rts
+ asl a
  tax
  lda.w ROWLO,x
  sta ptr
  lda.w ROWBK,x
  sta ptrb
  lda ty
  and #$001F
  xba
  lsr a
  lsr a
  lsr a
  sta.w LIADR
  lda ty
  and #$0020
  xba
  lsr a
  lsr a
  ora #$4000                    ; (so that it is not 0; cut off below)
  tsb.w LIADR
@cell:
  lda tx
  cmp.w LICOL
  bcc +
  rts
+ cmp mapw                      ; outside the map it stays black
  bcs @next
  tay
  lda [ptr],y
  and #$00FF
  cmp.w DARKT                   ; never dark
  bcc @next
  asl a
  tax
  lda.w CELLW,x
  sta.w LITMP
  tya                           ; lit?
  sec
  sbc.w LIF
  bmi @far
  lda.w LIT
  sec
  sbc tx
  bpl @put
@far:
  lda.w LITMP
  and #$E3FF
  ora #$1400
  sta.w LITMP
@put:
  ldx qlen
  cpx #128*4
  bcs @out
  tya
  and #$0020
  beq +
  lda #$0400
+ sta.w LITM2
  tya
  and #$001F
  ora.w LITM2
  ora.w LIADR
  and #$3FFF
  sta.l QUEUE,x
  lda.w LITMP
  sta.l QUEUE+2,x
  inx
  inx
  inx
  inx
  stx qlen
@next:
  inc tx
  bra @cell
@out:
  rts

; --- the changed rows of the windows (window.asm): as our map words to WOUT, then to the video memory (WDMA)
WinShow:
.IF BOOK == 2
  lda.w SKYON                   ; (rows of the sky wait there already)
  bne +
  stz wdman
+
.ELSE
  stz wdman
.ENDIF
  lda house
  beq +
  jmp HouseShow
+ 
  lda.w WANY
  and #$00FF
  bne +
  rts
+ lda #336                      ; cells per frame, about
  sta wleft
  ldy #0
@row:
  lda.w WX0,y
  and #$00FF
  cmp #$00FF
  bne +
  jmp @next
+ sta wcol
  lda wleft
  bpl +
  rts                           ; the rest in the next frame
+ lda wdman
  cmp #28*8
  bcc +
  rts
+ lda.w WX1,y
  and #$00FF
  sec
  sbc wcol
  inc a
  sta wcells
  lda wleft
  sec
  sbc wcells
  sta wleft
  sep #$20
  .ACCU 8
  lda #$FF
  sta.w WX0,y
  lda #0
  sta.w WX1,y
  rep #$20
  .ACCU 16
  phy
  tya                           ; place in WMAP and WOUT
  xba
  lsr a
  sta wput
  lda wcol
  asl a
  tsb wput
  tya
  clc
  adc.l $7E0065
  sta ty
  lda wcol
  clc
  adc.l $7E0063
  sta tx
@part:                          ; up to the next edge of a 32-cell map
  jsr CellAddr
  ldy wdman
  sta.w WDMA,y
  lda wput
  clc
  adc #WOUT&$FFFF
  sta.w WDMA+2,y
  lda #0
  sta.w WDMA+4,y
@cell:
  ldx wput
  lda.l WMAP,x
  beq @map
  jsr WinTile
  bra +
@map:
  jsr CellWord
+ ldx wput
  sta.l WOUT,x
  inx
  inx
  stx wput
  ldy wdman
  lda.w WDMA+4,y
  inc a
  inc a
  sta.w WDMA+4,y
  inc tx
  dec wcells
  beq @done
  lda tx
  and #$001F
  bne @cell
  tya
  clc
  adc #8
  sta wdman
  bra @part
@done:
  lda wdman
  clc
  adc #8
  sta wdman
  ply
@next:
  iny
  cpy #WROWS
  beq +
  jmp @row
+ sep #$20
  .ACCU 8
  stz.w WANY
  rep #$20
  .ACCU 16
  rts
WinTile:                        ; a map word of the original's window -> ours, in front of the sprites
  sta tmp
  and #$0FFF
  cmp #GLYPHS
  bcc @tile
  sbc #GLYPHS-TGLYPH
  cmp #256
  bcc +
  lda #0
  bra +
@tile:
  sec
  sbc.l $7E005F                 ; a tile of the map or the portrait: as it is, behind the sprites
  cmp #256
  bcs @letter
  sta tmp2
  jmp @colours
@letter:
  lda tmp
  and #$0FFF
  sec
  sbc.l $7E307C
  cmp #256
  bcs @none
  tax
  lda.l WINCODES,x
  and #$00FF
  bra +
@none:
  lda #0
+ ora #$2100
  sta tmp2
@colours:
  lda tmp                       ; colour sets 0-5 are the same as the original's
  xba
  lsr a
  lsr a
  and #$003C
  cmp #$0018
  bcc +
  cmp #$003C                    ; 15: white, as set 0; the others only differ in colour 15 of the letters: our set 7 has the menus' blue
  bne ++
  lda #0
  bra +
++ lda #$001C
+ xba
  ora tmp2
  rts

; --- a house: 32 columns made of the original's 36. Portrait: columns 2-16; panel: its frame and what is black between;
; a small window over it: moved left by 2 columns
HouseShow:
  lda.w PANY                    ; a window opens or closes: its rows and the map of the text in one picture, as in the original;
  and #$0002                    ; the people are covered in the next one
  beq +
  lda #256
+ clc
  adc #VBYTES-256
  sta wcells
  lda.w WANY
  and #$00FF
  bne +
  jmp @text
+ lda.w NBX                      ; first of our columns of the small window
  and #$00FF
  sec
  sbc #2
  bpl +
  lda #0
+ sta nbs
  lda.w NBW
  and #$00FF
  clc
  adc nbs
  sec
  sbc #32
  bcc +
  beq +
  eor #$FFFF
  inc a
  clc
  adc nbs
  sta nbs
+ ldy #0
@row:
  lda.w WX0,y
  and #$00FF
  cmp #$00FF
  bne +
  jmp @next
+ lda wcells
  sec
  sbc #64+64                    ; (and the time to start two transfers)
  bcs +
  jmp @text                    ; the rest in the next frame
+ sta wcells
  sep #$20
  .ACCU 8
  lda #$FF
  sta.w WX0,y
  lda #0
  sta.w WX1,y
  rep #$20
  .ACCU 16
  phy
  tya
  clc
  adc.l $7E0065
  sta ty
  lda.l $7E0063
  inc a
  inc a
  sta tx
  lda #0
  sta wcol
  jsr @open
@cell:
  lda 1,s
  sta nrow
  lda.w NBY                      ; inside the small window?
  and #$00FF
  sta tmp
  lda 1,s
  sec
  sbc tmp
  sta tmp
  lda.w NBH
  and #$00FF
  dec a
  cmp tmp
  bmi @house
  lda tmp
  bmi @house
  lda wcol
  sec
  sbc nbs
  bcc @house
  sta tmp
  lda.w NBW
  and #$00FF
  dec a
  cmp tmp
  bmi @house
  lda.w NBX
  and #$00FF
  clc
  adc tmp
  bra @have
@house:
  lda wcol
  cmp #15
  bcs +
  adc #2
  bra @have
+ jsr @under
  pha                           ; a window as high as the panel: no row left that shows the panel's sides; so they come from here
  lda nrow
  cmp #15
  bcc @clean
  cmp 3,s
  beq @clean
  pla
  cmp #15
  bne +
  lda #$2107
  jmp @word
+ cmp #31
  bne +
  lda #$2108
  jmp @word
+ lda #$2100
  jmp @word
@clean:
  pla
  cmp #15
  bne +
  lda #18
  bra @have
+ cmp #31
  bne +
  lda #37
  bra @have
+ lda #19
@have:                          ; the original's column
  asl a
  sta tmp
  lda nrow
  xba
  lsr a
  ora tmp
  tax
  lda.l WMAP,x
  jsr WinTile
@word:
  ldx wput
  sta.l WOUT,x
  inx
  inx
  stx wput
  ldy wdman
  lda.w WDMA+4,y
  inc a
  inc a
  sta.w WDMA+4,y
  inc tx
  inc wcol
  lda wcol
  cmp #32
  beq @done
  lda tx
  and #$001F
  beq +
  jmp @cell
+ lda wdman
  clc
  adc #8
  sta wdman
  jsr @open
  jmp @cell
@done:
  lda wdman
  clc
  adc #8
  sta wdman
  ply
@next:
  iny
  cpy #16
  beq +
  jmp @row
+ sep #$20
  .ACCU 8
  stz.w WANY
  rep #$20
  .ACCU 16
  bra @text
@full:                          ; the rest in the next frame
  rts
@text:                          ; the text of the panel: changed tiles, then the map, as much as fits
  lda.w PANY
  and #$0001
  bne +
  jmp @map
+   ldx #0
@tiles:
  lda.l PX0,x
  and #$00FF
  cmp #$0010
  bcs +
  sta tmp
  lda wcells
  cmp #256+32
  bcc @full
  lda wdman
  cmp #12*8
  bcs @full
  phx
  txa                           ; row * 16 + column
  asl a
  asl a
  asl a
  asl a
  adc tmp
  sta tmp2
  asl a
  asl a
  asl a
  adc #$1800
  ldy wdman
  sta.w WDMA,y
  lda tmp2
  asl a
  asl a
  asl a
  asl a
  adc #PBUF&$FFFF
  sta.w WDMA+2,y
  lda.l PX1,x
  and #$00FF
  sec
  sbc tmp
  inc a
  asl a
  asl a
  asl a
  asl a
  sta.w WDMA+4,y
  eor #$FFFF
  sec
  adc wcells
  sec
  sbc #32
  sta wcells
  tya
  clc
  adc #8
  sta wdman
  plx
  sep #$20
  .ACCU 8
  lda #$FF
  sta.l PX0,x
  lda #0
  sta.l PX1,x
  rep #$20
  .ACCU 16
+ inx
  cpx #16
  bne @tiles
  lda #1
  trb.w PANY
@map:
  lda.w PANY
  and #$0002
  beq @end
  lda wcells
  cmp #PROWS*64+32
  bcc @end
  lda wdman
  cmp #31*8
  bcs @end
  jsr PanelMap
  ldy wdman
  lda #$1400
  sta.w WDMA,y
  lda #PMAP&$FFFF
  sta.w WDMA+2,y
  lda #PROWS*64
  sta.w WDMA+4,y
  tya
  clc
  adc #8
  sta wdman
  lda #2
  trb.w PANY
@end:
  rts
@under:                         ; the panel beside a small window: that has written over the row, so take another one. Keeps A
  pha
  lda.w NBH
  and #$00FF
  beq +
  clc
  adc.w NBY
  and #$00FF
  cmp nrow
  bcc +
  beq +
  lda.w NBY
  and #$00FF
  dec a
  cmp nrow
  bpl +
  sta nrow
  cmp #1
  bpl +
  lda.w NBH                     ; it begins at the top: the row below it
  clc
  adc.w NBY
  and #$00FF
  sta nrow
+ pla
  rts
@open:                          ; a new piece of the row at tx, ty, column wcol; the row number is on the stack below our return address
  jsr CellAddr
  ldy wdman
  sta.w WDMA,y
  lda 3,s
  xba
  lsr a
  sta tmp
  lda wcol
  asl a
  ora tmp
  sta wput
  clc
  adc #WOUT&$FFFF
  sta.w WDMA+2,y
  lda #0
  sta.w WDMA+4,y
  rts
PanelMap:                       ; BG3: 14 rows of 16 tiles, white; nothing where a small window lies
  ldx #0
  ldy #0
@row:
  stz wcol
@cell:
  lda #$2DF0                    ; an empty one (256+240)
  sta tmp
  lda wcol
  cmp #16
  bcs @put
  lda.w NBW
  and #$00FF
  beq @tile
  lda.w NBY                      ; row Y of the text = row Y+1 of the field
  and #$00FF
  dec a
  sta tmp2
  tya
  sec
  sbc tmp2
  bmi @tile
  sta tmp2
  lda.w NBH
  and #$00FF
  dec a
  cmp tmp2
  bmi @tile
  lda wcol                      ; and its columns: ours are half a cell to the left of the field's
  clc
  adc #16
  sec
  sbc nbs
  bmi @tile
  sta tmp2
  lda.w NBW
  and #$00FF
  cmp tmp2
  bpl @put
@tile:
  tya
  asl a
  asl a
  asl a
  asl a
  adc wcol
  ora #$2D00                    ; in front, colours 12-15
  sta tmp
@put:
  lda tmp
  sta.l PMAP,x
  inx
  inx
  inc wcol
  lda wcol
  cmp #32
  bne @cell
  iny
  cpy #PROWS
  bne @row
  rts

HouseTiles:                     ; the tiles of a portrait, PACKN blocks from PACKPTR; the field is dark. Called by the logic, 8 bits
  .ACCU 8
  .INDEX 8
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
  jsl WinClear
  lda #2
  sta phase
  lda #1
  sta house
  sta.w WOPEN                   ; masks look at the portrait from now on (and the byte behind it, PANY)
  stz.w NBW
  jsr PanelMap
  jsr Dark
  .ACCU 8
  ldx #$2000
  ldy.w PACKPTR
  lda.w PACKPTR+2
  jsr SrcVram
  rep #$20
  .ACCU 16
  lda.w PACKN
  xba
  asl a
  tax
  sep #$20
  .ACCU 8
  jsr Go
  ldx #$1400                    ; the map of BG3
  ldy #PMAP&$FFFF
  lda #PMAP>>16
  jsr SrcVram
  ldx #PROWS*64
  jsr Go
  rep #$20
  .ACCU 16
  lda #15
  sta bright
  stz phase
  pld
  plb
  plp
  rtl


Flush:
  ldx #0
- cpx qlen
  beq +
  lda.l QUEUE,x
  sta $2116
  lda.l QUEUE+2,x
  sta $2118
  inx
  inx
  inx
  inx
  bra -
+ stz qlen
  rts

; --- the sprite list: the original's actors in its order; every 16x16 cell is one of our sprites.
; Their pictures come into the video memory when they are needed (GetCell): 128 places of 16x16 dots.
Sprites:
  phb
  pea $7E7E
  plb
  plb
  lda #VBYTES                   ; what the windows need goes off the pictures
  ldy #0
- cpy wdman
  bcs @queue
  sec
  sbc.w WDMA+4,y
  sec
  sbc #32                       ; (the time to start it)
  iny
  iny
  iny
  iny
  iny
  iny
  iny
  iny
  bra -
@queue:                         ; so does the time for single cells (as long as 40 bytes each) and for new colours
  pha
  lda qlen
  asl a
  sta tmp
  asl a
  asl a
  adc tmp
  sta tmp
  pla
  sec
  sbc tmp
  sta tmp
  lda.w $221F
  and #$00FF
  beq +
  lda tmp
  sec
  sbc #480
  sta tmp
+ lda tmp
  asl a                         ; / 128
  bcc +
  lda #0
+ xba
  and #$00FF
  cmp #UPMAX
  bcc +
  lda #UPMAX
+ sta upmax
  lda oamhi                     ; ninth bits of x: rarely set
  beq +
  stz oamhi
  ldx #30
- stz.w OAM+$200,x
  dex
  dex
  bpl -
+ stz oamn
  stz upn
  inc stamp
  bne +
  inc stamp
+ jsr ActorOff
  lda pcy
  sec
  sbc camy
  clc
  adc #FIELDTOP
  sta offy
  lda.w $364A                   ; first mask cell
  and #$00FF
  asl a
  asl a
  sta maskc
  stz skipc
  lda.w ICN
  and #$00FF
  beq @all
  lda.w FITDX                   ; a menu with icons: first its cursor, then they, then everybody else
  and #$00FF
  eor #$0080
  sec
  sbc #$0080
  asl a
  asl a
  asl a
  clc
  adc offx
  sta offx
  ldx #$0040
@cursor:
  lda.w $2E74,x
  and #$00FF
  cmp #$0040
  bcs @icons
  tax
  lda.w $2F38,x
  bit #$0008
  bne @cursor
  and #$0007
  cmp #1
  bne @cursor
  lda.w $2F38,x
  sta aflag
  phx
  jsr Actor
  plx
  bra @cursor
@icons:
  jsr Icons
  jsr ActorOff
  inc skipc
@all:
  ldx #$0040
@actor:
  lda.w $2E74,x                 ; the next in the list
  and #$00FF
  cmp #$0040
  bcc +
  jmp SpritesEnd
+ tax
  lda.w $2F38,x
  bit #$0008                    ; hidden
  bne @actor
  sta aflag
  lda skipc
  beq +
  lda aflag
  and #$0007
  cmp #1
  beq @actor
+ 
  stz.w LACKS
  lda oamn
  sta.w OAMSAV
  phx
  jsr Actor
  plx
  lda.w PORTR                   ; a large portrait shows when all of its pictures are there
  and #$00FF
  beq +
  lda.w LACKS
  beq +
  lda.w OAMSAV
  sta oamn
+ lda oamn
  cmp #$0200
  bcc @actor
Icons:                          ; the icons of the open menu, in front of its window
.IF BOOK == 2
  jsr IconSets
.ENDIF
  ldx #0
@icon:
  phx
  lda.l ICONS,x
  and #$00FF
  asl a
  asl a
  asl a
  sta px
  lda.w $0063                   ; the original's camera in cells
  asl a
  asl a
  asl a
  clc
  adc px
  sec
  sbc camx
  sta px
  lda.l ICONS+1,x
  and #$00FF
  asl a
  asl a
  asl a
  sta sy
  lda.w $0065
  asl a
  asl a
  asl a
  clc
  adc sy
  sec
  sbc camy
  clc
  adc #FIELDTOP
  sta sy
  lda.l ICONS+2,x
  and #$003F
  clc
  adc #ICCELL
  sta gcell
  lda.l ICONS+2,x
.IF BOOK == 2
  and #$00C0                    ; colour set 0 to 3 of ours
.ELSE
  and #$0040                    ; colour set 0 or 1 of ours
.ENDIF
  asl a
  asl a
  asl a
  ora #$3000
  sta attr
  lda px
  cmp #241
  bcs +
  jsr Cell1
+ plx
  inx
  inx
  inx
  inx
  txa
  lsr a
  lsr a
  sep #$20
  .ACCU 8
  cmp.w ICN
  rep #$20
  .ACCU 16
  bne @icon
  rts
ActorOff:                       ; where the original's screen lies on ours
  lda pcx
  sec
  sbc camx
  ldx ring
  beq +
  and #$07FF                    ; on a ring the camera may have come round
  cmp #$0400
  bcc +
  ora #$F800
+ sta offx
  rts
SpritesEnd:                     ; what the last frame used beyond this one's goes below the picture
  ldx oamn
  lda #$F000
- cpx oaml
  bcs +
  sta.w OAM,x
  inx
  inx
  inx
  inx
  bra -
+ lda oamn
  sta oaml
  plb
  rts

Calm:                           ; A = picture of figure X -> the one to show (options.asm)
  sta tmp
  lda.w CALM
  and #$00FF
  beq @same
  lda aflag                     ; class 4: the people and the monsters of an area
  and #$0007
  cmp #4
  bne @same
  lda tmp
  cmp #$0070                    ; (from here on: six pictures in a row, not four steps)
  bcs @same
  jsl CalmStep
@same:
  lda tmp
  rts
Actor:
  jsr ActorAt
  lda ax
  clc
  adc offx
  sta ax
  cmp #320                      ; far off
  bcc +
  cmp #$FFC0
  bcs +
  rts
+ lda ay
  clc
  adc offy
  sta ay
  cmp #FIELDTOP+128+72
  bcc +
  cmp #$FFB0
  bcs +
  rts
+ stz.w PKR
  lda.w PORTR
  and #$00FF
  bne +
  stz.w PKOK
  bra @draw
+ lda aflag                     ; a large portrait: 64 cells, and mostly nothing has changed since the last step
  and #$0007
  cmp #5
  bne @draw
  stz.w PKC
  lda.w PKOK
  beq @new
  lda.w DISON
  bne @new
  cpx.w PKX
  bne @new
  lda ax
  cmp.w PKAX
  bne @new
  lda ay
  cmp.w PKAY
  bne @new
  lda.w $2EF8,x
  and #$00FF
  cmp.w PKPIC
  bne @new
  lda aflag
  cmp.w PKFLAG
  bne @new
  lda oamn
  cmp.w PKO
  bne @new
  inc.w PKR
  bra @draw
@new:
  stz.w PKOK
  stz.w PKC
  stx.w PKX
  lda ax
  sta.w PKAX
  lda ay
  sta.w PKAY
  lda.w $2EF8,x
  and #$00FF
  sta.w PKPIC
  lda aflag
  sta.w PKFLAG
  lda oamn
  sta.w PKO
  lda #2
  sta.w PKR
@draw:
  lda.w $2EF8,x                 ; picture
  and #$00FF
  jsr Calm
  asl a
  sta tmp
  lda aflag                     ; class: table of pictures, first pattern, colours
  and #7
  tax
  lda.w $2E63,x
  and #$FF00
  sta tmp2
  lda.w $2E5C,x
  and #$00FF
  ora tmp2
  clc
  adc tmp
  ora #$8000
  tay
  lda.w $2E53,x
  and #$FF00
  sta patb
  lda.w $2E4C,x
  and #$00FF
  tsb patb
  lda.w $2E6C,x
  and #$00FF
  sta clsc
  lda.w $0000,y
  ora #$8000
  tay
@part:                          ; a picture has one or more parts, each with its colours; 0 = end
  lda.w $0000,y                 ; pieces, colours
  and #$00FF
  bne +
  lda.w PKR
  bne @portrait
  rts
@portrait:
  cmp #1
  beq @kept
  lda oamn
  sta.w PKE
  lda.w PKC
  sta.w PKA
  lda.w LACKS
  bne @lacks
  inc.w PKOK
@lacks:
  rts
@kept:                          ; it is in the list as it was: only its pictures' places stay in use, and the ninth bits of x are set again
  lda.w PKC
  cmp.w PKA
  beq @same
  ldx.w PKX                     ; other colour sets
  jmp @new
@same:
  ldx.w PKO
@sprite:
  lda.w OAM+2,x                 ; tile -> place * 2 (TileOf the other way round)
  lsr a
  and #$00F0
  sta tmp
  lda.w OAM+2,x
  and #$000E
  ora tmp
  tay
  lda stamp
  sta.w USED,y
  lda.w OAM,x                   ; (on the right none reaches beyond the edge: only one on the left can lie at 240 and more)
  and #$00FF
  cmp #$00F0
  bcc @inside
  lda.w PORTR
  and #$00FF
  cmp #1
  bne @inside
  jsr HighX
@inside:
  inx
  inx
  inx
  inx
  cpx.w PKE
  bcc @sprite
  stx oamn
  rts
+ sta pcs
  lda aflag
  sta partf
  lda.w $0001,y
  and #$00FF
  clc
  adc clsc
  tsb partf                     ; the header can also ask for a place in front of the map (bit 7)
  and #$000F
.IF BOOK == 2
  jsr SetFor
.ELSE
  jsr GetSet
.ENDIF
  asl a
  xba                           ; our colour set in bits 9-11
  ldx partf
  pha
  txa
  and #$0080
  beq +
  pla
  ora #$2000                    ; in front of the map
  bra ++
+ pla
  ora #$1000                    ; behind it
++ sta attrb
  lda.w PKR
  beq @pieces
  lda.w PKC
  asl a
  adc #0
  eor attrb
  sta.w PKC
  lda.w PKR
  cmp #1
  bne @pieces
  lda pcs                       ; kept: on to the next part
  asl a
  asl a
  sta tmp
  tya
  sec
  adc tmp
  inc a
  tay
  jmp @part
@pieces:
  iny
  iny
@piece:                         ; down, right, pattern, shape
  lda.w $0000,y
  and #$00FF
  eor #$0080                    ; (signed byte to word)
  sec
  sbc #$0080
  clc
  adc ay
  sta py
  lda.w $0001,y
  and #$00FF
  eor #$0080
  sec
  sbc #$0080
  clc
  adc ax
  sta px
  lda.w $0002,y
  and #$00FF
  asl a
  clc
  adc patb
  lsr a
  sta pcell
  lda.w $0003,y
  and #$00FF
  sta shape
  bit #$00A1                    ; 32 wide, 64 high or upside down?
  bne @big
  bit #$0008
  beq +
  lda attrb
  ora #$4000
  bra ++
+ lda attrb
++ sta attr
  lda px
  cmp #256
  bcc +
  cmp #$FFF1
  bcc @next
+ phy
  lda shape                     ; nearly all pieces: 16 wide, 16 or 32 high
  bit #$0010
  beq @last
  lda pcell
  and #$01FD
  sta pcell
  ora #2
  sta gcell
  lda py
  clc
  adc #16
  sta sy
  jsr Cell1
@last:
  lda pcell
  and #$01FF
  sta gcell
  lda py
  sta sy
  jsr Cell1
  ply
  bra @next
@big:
  phy
  jsr Piece
  ply
@next:
  iny
  iny
  iny
  iny
  dec pcs
  beq +
  jmp @piece
+ jmp @part

Cell1:                          ; cell gcell at px, sy
  lda sy
  cmp #FIELDTOP+128
  bcc +
  cmp #$FFF1
  bcs +
  rts
+ ldx gcell
  lda.w SLOTOF,x
  and #$00FF
  cmp #$00FE                    ; no dot in it: no sprite
  bcc +
  bne @slow
  rts
+ asl a
  tay
  txa
  sec
  sbc maskc                     ; a mask may have changed
  cmp #64
  bcs @here
  tax
  lda.w MASKNEW,x
  and #$00FF
  bne @slow
@here:
  lda.w DISON                   ; (a boss dissolves)
  bne @slow
  lda stamp
  sta.w USED,y
@put:
  tyx
  lda.l TileOf,x
  ora attr
  ldx oamn
  cpx #$0200
  bcs @no
  sta.w OAM+2,x
  lda sy
  xba
  and #$FF00
  sta tmp
  lda px
  and #$00FF
  ora tmp
  sta.w OAM,x
  lda px
  bpl +
  jsr HighX
+ inx
  inx
  inx
  inx
  stx oamn
@no:
  rts
@slow:
  jsr GetCell
  bcc @put
  rts
TileOf:                         ; place * 2 -> tile: 8 places in two rows of 16 tiles
.REPT 16 INDEX R
.REPT 8 INDEX C
  .dw R*32+C*2
.ENDR
.ENDR
HighX:                          ; sprite at OAM+X lies left of the screen: ninth bit of x; keeps X
  phx
  inc oamhi
  txa
  lsr a
  lsr a
  pha
  and #3
  asl a
  tay
  pla
  lsr a
  lsr a
  tax
  sep #$20
  .ACCU 8
  lda.b #1
- dey
  bmi +
  asl a
  bra -
+ ora.w OAM+$200,x
  sta.w OAM+$200,x
  rep #$20
  .ACCU 16
  plx
  rts

Piece:                          ; shape: 1 = 32 dots wide, 8 = mirrored, $30 = 16, 32, 64 dots high, $80 = upside down
  lda attrb
  sta attr
  stz wide
  stz flipx
  stz flipy
  lda shape
  bit #1
  beq +
  inc wide
+ bit #8
  beq +
  lda attr
  ora #$4000
  sta attr
  lda wide
  sta flipx
+ lda shape
  bit #$80
  beq +
  lda attr
  ora #$8000
  sta attr
+ lda shape
  lsr a
  lsr a
  lsr a
  lsr a
  and #3
  cmp #2
  bne +
  lda #3
+ sta high                      ; rows less one: 0, 1, 3
  bit attr
  bpl +
  sta flipy
+ asl a                         ; the pattern number of a big piece is rounded down
  ora wide
  eor #$FFFF
  and pcell
  sta pcell
  stz row
@row:
  lda row
  asl a
  asl a
  asl a
  asl a
  clc
  adc py
  sta sy
  cmp #FIELDTOP+128
  bcc +
  cmp #$FFF1
  bcs +
  jmp @below
+ stz colm
  lda px
  sta sx
@col:
  lda sx
  cmp #256
  bcc +
  cmp #$FFF1
  bcc @right
+ lda colm
  eor flipx
  sta tmp
  lda row
  eor flipy
  asl a
  clc
  adc tmp
  adc pcell
  and #$01FF
  sta gcell
  tax                           ; the short way, as in Cell1: its picture is there and has no mask (a large portrait: 64 cells in every step)
  lda.w DISON
  bne @long
  lda.w SLOTOF,x
  and #$00FF
  cmp #$00FE
  bcs @long
  asl a
  tay
  txa
  sec
  sbc maskc
  cmp #64
  bcc @long
  lda stamp
  sta.w USED,y
  tyx
  lda.l TileOf,x
  ora attr
  ldx oamn
  cpx #$0200
  bcs @right
  sta.w OAM+2,x
  lda sy
  xba
  and #$FF00
  sta tmp
  lda sx
  and #$00FF
  ora tmp
  sta.w OAM,x
  lda sx
  bpl +
  jsr HighX
+ inx
  inx
  inx
  inx
  stx oamn
  bra @right
@long:
  jsr OneCell
@right:
  lda sx
  clc
  adc #16
  sta sx
  inc colm
  lda wide
  cmp colm
  bcc @below
  jmp @col
@below:
  inc row
  lda high
  cmp row
  bcc +
  jmp @row
+ rts

OneCell:                        ; gcell at sx, sy
  ldx oamn
  cpx #$0200
  bcc +
  rts
+ jsr GetCell
  bcc +
  rts
+ tya                           ; place * 2 -> tile: 8 places in two rows of 16 tiles
  and #$000F
  sta tmp
  tya
  and #$00F0
  asl a
  ora tmp
  ora attr
  ldx oamn
  sta.w OAM+2,x
  sep #$20
  .ACCU 8
  lda sx
  sta.w OAM,x
  lda sy
  sta.w OAM+1,x
  rep #$20
  .ACCU 16
  txa
  clc
  adc #4
  sta oamn
  lda sx
  bpl +
  jsr HighX
+ rts

SolidPic:
  .REPT 64
  .dw $FFFF
  .ENDR
QuadPic:                        ; 16 pictures of four quarters: bit 0 upper left, 1 upper right, 2 lower left, 3 lower right
.REPT 16 INDEX Q
.REPT 4 INDEX T
.REPT 16
  .dw ((Q>>T)&1)*$FFFF
.ENDR
.ENDR
.ENDR
; --- gcell -> Y = its place * 2; carry = it is not there (yet)
GetCell:
  ldx gcell
  lda.w DISON
  beq @normal
  cpx.w DISLO
  bcc @normal
  cpx.w DISHI
  bcs @normal
  lda.w DISM                    ; one of the pictures of a boss that dissolves
  bne +
  sec                           ; nothing is left of it
  rts
+ lda.w SLOTOF,x
  and #$00FF
  cmp #$00FE
  bcs @normal                   ; (not there yet: first as it is; or empty)
  asl a
  tay
  txa
  sec
  sbc.w DISLO
  tax
  lda.l DISOK,x
  eor.w DISST
  and #$00FF
  bne +
  jmp @here                     ; it is made for this step
+
  lda upn
  cmp upmax
  bcc +
  jmp @here                     ; in the next frame
+
  phy
  jsl DisCell
  ply
  jmp @queue
@normal:
  txa                           ; a mask that covers everything? Then the picture all of these share; one that covers nothing: no sprite
  sec
  sbc maskc
  cmp #64
  bcs @own
  asl a
  asl a
  tax
  lda.l MASKST,x
  beq @mixed
  cmp.l MASKST+2,x
  bne @mixed
  cmp #MCOVER
  beq @solid
  sec
  rts
@solid:
  ldx #SOLID
  stx gcell
  lda.w SLOTOF,x
  and #$00FF
  cmp #$00FF
  beq @whole
  asl a
  tay
  jmp @here
@whole:
  lda upn
  cmp upmax
  bcc +
  sec
  rts
+ lda #SolidPic&$FFFF
  sta gsrc
  lda #SolidPic>>16
  sta gbank
  ldy #$FFFF
  jmp @place
@mixed:
  ldx gcell
@own:
  lda.w SLOTOF,x
  and #$00FF
  cmp #$00FE
  bcc +
  bne @source
  rts                           ; empty (carry set)
+
  asl a
  tay
  lda gcell                     ; a mask may have changed
  sec
  sbc maskc
  cmp #64
  bcs @here
  tax
  lda.w MASKNEW,x
  and #$00FF
  bne @mask
@here:
  lda stamp
  sta.w USED,y
  clc
  rts
@source:                        ; not there: where does it come from?
  ldy #$FFFF
  lda gcell
  sec
  sbc maskc
  cmp #64
  bcs @rom
  tax
@mask:                          ; X = mask
  lda upn
  cmp upmax
  bcc +
  jmp @no
+
  sep #$20
  .ACCU 8
  stz.w MASKNEW,x
  rep #$20
  .ACCU 16
  txa
  xba
  lsr a
  clc
  adc #MASKBUF&$FFFF
  sta gsrc
  lda #$007F
  sta gbank
  bra @place
@rom:
  lda upn
  cmp upmax
  bcc +
  jmp @no
+
  lda gcell                     ; the edge of the light against a window
  ora #$8000
  sec
  sbc.l LMB
  cmp #20
  bcs +
  lda gcell
  and #$001F
  tax
  lda.l LMS,x
  and #$000F
  xba
  lsr a
  clc
  adc #QuadPic&$FFFF
  sta gsrc
  lda #QuadPic>>16
  sta gbank
  ldy #$FFFF
  jmp @place
+ lda gcell
  and #$01FC                    ; 4 cells per block of 256 words
  tax
  lda.l BLOCKS+2,x
  and #$00FF
  beq @no
  sta gbank
  lda gcell
  and #3
  xba
  lsr a
  clc
  adc.l BLOCKS,x
  sta gsrc
  ldy #126                      ; without a single dot? Then it needs no place and no sprite (the stars of the last fight are 32 x 64 dots, nearly all empty)
- lda [gsrc],y
  bne +
  dey
  dey
  bpl -
  ldx gcell
  sep #$20
  .ACCU 8
  lda #$FE
  sta.w SLOTOF,x
  rep #$20
  .ACCU 16
  sec
  rts
+ ldy #$FFFF
@place:
  cpy #$FFFF
  bne @queue
  ldy hand                      ; the next place that this frame does not use
  ldx #128
- iny
  iny
.IF BOOK == 2
  cpy.w SLOTTOP
.ELSE
  cpy #256
.ENDIF
  bcc +
  ldy #0
+ lda.w USED,y
  cmp stamp
  bne @free
  dex
  bne -
@no:
  inc.w LACKS
  sec
  rts
@free:
  sty hand
  ldx KEY,y
  bmi +
  sep #$20
  .ACCU 8
  lda #$FF
  sta.w SLOTOF,x
  rep #$20
  .ACCU 16
+ ldx gcell
  txa
  sta.w KEY,y
  tya
  lsr a
  sep #$20
  .ACCU 8
  sta.w SLOTOF,x
  rep #$20
  .ACCU 16
@queue:
  lda upn                       ; 6 bytes: place, source
  asl a
  sta tmp2
  asl a
  adc tmp2
  tax
  tya
  sta.w UPQ,x
  lda gsrc
  sta.w UPQ+2,x
  lda gbank
  sta.w UPQ+4,x
  inc upn
  jmp @here

GetSet:                         ; A = the original's sprite colour set -> A = ours
.IF BOOK == 2
  ldx scene                     ; the last scene: two pairs of figures share a set
  cpx #JSCENE
  bne +
  ldx #0
  cmp #2
  beq ++
  ldx #JOIN2-JOIN1
  cmp #0
  bne +
++ jsr JoinTiles
+
.ENDIF
  sta tmp
  tax
  lda.w SPALOF,x
  and #$00FF
  cmp #$00FF
  beq @new
  pha                           ; it has it already: needed in this picture
  asl a
  tax
  lda stamp
  sta.l SETUSE,x
  pla
  rts
@new:
  ldx #0                        ; a free one
- lda.w SPALP,x
  and #$00FF
  cmp #$00FF
  bne +
  jmp @free
+ inx
  cpx #8
  bne -
  lda #0                        ; none: the one that nobody has needed for the longest time, never one of this picture
  pha                           ; for so long
  pha                           ; this one
  ldx #7
- phx
  lda.w SPALP,x
  and #$00FF
  cmp #16
.IF BOOK == 2
  bcc +
  lda.l ICBIT,x                 ; one of the icons' four: free for a figure if no icon on screen needs it
  and #$00FF
  and.l ICKEEP
  bne @keep
  lda #1
  bra @age
+
.ELSE
  bcs @keep                     ; a menu's icons have it
.ENDIF
  txa
  asl a
  tax
  lda stamp
  sec
  sbc.l SETUSE,x
@age:
  cmp 5,s
  bcc @keep
  beq @keep
  sta 5,s
  lda 1,s
  sta 3,s
@keep:
  plx
  dex
  bpl -
  plx
  pla
  beq @full
  phx
  lda.w SPALP,x                 ; its owner has none any more
  and #$00FF
.IF BOOK == 2
  cmp #16
  bcs +                         ; (the icons)
.ENDIF
  tax
  sep #$20
  .ACCU 8
  lda #$FF
  sta.w SPALOF,x
  rep #$20
  .ACCU 16
+ plx
  bra @free
@full:                          ; more than eight in one picture: this figure borrows the last one, whose owner keeps his colours. Counted for the tests
  lda.l SETMISS
  inc a
  sta.l SETMISS
  lda #7
  rts
@free:
  sep #$20
  .ACCU 8
  lda tmp
  sta.w SPALP,x
  rep #$20
  .ACCU 16
  txa
  ldx tmp
  sep #$20
  .ACCU 8
  sta.w SPALOF,x
  rep #$20
  .ACCU 16
  phy
  pha
  asl a
  tax
  lda stamp
  sta.l SETUSE,x
  lda 1,s
  tax
  lda tmp
  jsr SpriteSet
  lda upmax                     ; (the colours take the time of four pictures)
  sec
  sbc #4
  bpl +
  lda #0
+ sta upmax
  pla
  ply
@end:
  rts

.IF BOOK == 2
; --- a menu's icons take four of the eight colour sets for sprites, its cursor and the black covers one. The other three are for figures that one can see
ICBIT: .db 1, 2, 4, 8, 0, 0, 0, 0
IconSets:                       ; before the icons are drawn: which of their four sets do they need? Those they get (back); the others are for the figures (GetSet). A box "Adol gets ..." has one icon
  lda #1                        ; the first one always stays: SetFor and SpriteSet see by it that icons are there
  sta tmp2
  lda.w ICN
  and #$00FF
  asl a
  asl a
  tax
- dex
  dex
  dex
  dex
  phx
  lda.l ICONS+2,x
  and #$00C0
  asl a
  asl a
  xba
  tax
  lda.l ICBIT,x
  and #$00FF
  tsb tmp2
  plx
  bne -
  lda tmp2
  sta.l ICKEEP
  ldx #3
@set:
  lda.l ICBIT,x
  and tmp2
  and #$00FF
  beq @next
  txa
  clc
  adc #$001A
  sta tmp
  lda.w SPALP,x
  and #$00FF
  cmp tmp
  beq @next
  phx
  cmp #16
  bcs +
  tax                           ; the figure that has it looks for another one
  sep #$20
  .ACCU 8
  lda #$FF
  sta.w SPALOF,x
  rep #$20
  .ACCU 16
  lda 1,s
  tax
+ sep #$20
  .ACCU 8
  lda tmp
  sta.w SPALP,x
  rep #$20
  .ACCU 16
  lda tmp
  jsr SpriteSet
  lda upmax                     ; (the colours take the time of four pictures)
  sec
  sbc #4
  bpl +
  lda #0
+ sta upmax
  plx
@next:
  dex
  bpl @set
  rts
SetFor:                         ; Actor: A = the original's colour set of the part at Y -> A = ours
  pha
  lda.w SPALP
  and #$00FF
  cmp #16
  bcc @plain                    ; no icons: all eight are for the figures
  cmp #32
  bcs @plain
  lda aflag
  and #7
  cmp #1
  beq @plain                    ; the cursor
  cmp #2
  bne @figure
  lda 1,s                       ; what hides people behind a window: black, colours 1 and 15 of its set. The cursor's set has them as well (SpriteSet)
  cmp #$000C
  bne @plain
  pla
  lda #$000B
  jmp GetSet
@figure:
  jsr PartSeen
  bcs @plain
  lda 1,s                       ; nobody sees it: the set that it has, or a free one, which it gives back as soon as somebody else needs it
  tax
  lda.w SPALOF,x
  and #$00FF
  cmp #$00FF
  bne @own
  ldx #7
- lda.w SPALP,x
  and #$00FF
  cmp #$00FF
  beq @free
  dex
  bpl -
  lda #0
@own:
  plx
  rts
@free:
  pla
  jsr GetSet
  pha
  asl a
  tax
  lda stamp
  dec a
  sta.l SETUSE,x
  pla
  rts
@plain:
  pla
  jmp GetSet
PartSeen:                       ; Y = the part, pcs -> carry: it is in the picture, and not wholly below the windows. Keeps Y
  lda house                     ; (a house and a large portrait have their own things in WMAP)
  bne +
  lda.w PORTR
  and #$00FF
  beq ++
+ sec
  rts
++ phy
  lda pcs
  sta.w JLINE
@piece:
  iny
  iny
  lda.w $0003,y                 ; shape
  and #$00FF
  sta.w JDOT
  lda.w $0001,y                 ; first and last column of dots
  and #$00FF
  eor #$0080
  sec
  sbc #$0080
  clc
  adc ax
  sta.w JPA
  lda.w JDOT
  and #1
  beq +
  lda #16
+ clc
  adc #15
  adc.w JPA
  bmi @next                     ; left of the picture
  cmp #256
  bcc +
  lda #255
+ sta.w JPB
  lda.w JPA
  bpl +
  lda #0
+ cmp #256
  bcs @next                     ; right of it
  sta.w JPA
  lda.w $0000,y                 ; first and last line
  and #$00FF
  eor #$0080
  sec
  sbc #$0080
  clc
  adc ay
  sta.w JQA
  lda.w JDOT
  and #$0030
  beq +
  cmp #$0020
  lda #16
  bcc +
  lda #48
+ clc
  adc #15
  adc.w JQA
  bmi @next                     ; above the picture
  cmp #FIELDTOP
  bcc @next
  cmp #FIELDTOP+128
  bcc +
  lda #FIELDTOP+127
+ sta.w JQB
  lda.w JQA
  bmi +
  cmp #FIELDTOP+128
  bcs @next                     ; below it
  cmp #FIELDTOP
  bcs ++
+ lda #FIELDTOP
++ sta.w JQA
  jsr PartBare
  bcs @end
@next:
  iny
  iny
  dec.w JLINE
  beq +
  jmp @piece
+ clc
@end:
  ply
  rts
PartBare:                       ; dots JPA-JPB, lines JQA-JQB of our picture -> carry: some of it is not below a window. Keeps Y
  phy
  ldx #0                        ; dots -> cells from the original's camera, as in WMAP
- lda pcx
  and #7
  clc
  adc.w JPA,x
  sec
  sbc offx
  lsr a
  lsr a
  lsr a
  sta.w JPA,x
  cmp #64
  bcs @out
  lda pcy
  and #7
  clc
  adc.w JQA,x
  sec
  sbc offy
  lsr a
  lsr a
  lsr a
  sta.w JQA,x
  cmp #WROWS
  bcs @out
  inx
  inx
  cpx #4
  bne -
@row:
  lda.w JQA
  xba
  lsr a
  adc.w JPA
  adc.w JPA
  tax
  lda.w JPB
  sec
  sbc.w JPA
  tay
- lda.l WMAP,x
  beq @out                      ; the map of the scene shows here
  inx
  inx
  dey
  bpl -
  lda.w JQB
  inc.w JQA
  cmp.w JQA
  bcs @row
  ply
  clc
  rts
@out:
  ply
  sec
  rts

; --- the last scene (34): eight people, Adol and the black that hides two heads behind the text window have ten colour sets, the SNES has eight for sprites. Set 2 goes into set 1 (14 colours together) and
; set 0 into set 6 (15): each belongs to one figure with one picture of two cells, and this picture gets the numbers that its colours have in the shared set, once, in RAM
.DEFINE JSCENE  34
.DEFINE JOINBUF $7F7CA0         ; 640 bytes: of four cells the pictures use the first and the third, so the second picture lies between those of the first
.DEFINE JPA     $020A           ; (places of unseen.asm, free outside of it) a line's planes, before and after
.DEFINE JPB     $020C
.DEFINE JQA     $0212
.DEFINE JQB     $0214
.DEFINE JDOT    $0216
.DEFINE JLINE   $0218
.DEFINE JREC    $021A
JoinTiles:                      ; X = JOIN1 or JOIN2 (from JOIN1) -> A = the set to take. Keeps Y
  stx.w JREC
  lda.l JOIN1,x                 ; its block in the original's video memory
  tax
  lda.l BLOCKS+2,x
  and #$00FF
  cmp #$007F
  bne +
  jmp @there                    ; done already
+ phy
  sta gbank
  lda.l BLOCKS,x
  sta gsrc
  ldy #0
@tile:
  lda #8
  sta.w JLINE
@line:
  lda [gsrc],y
  sta.w JPA
  tya
  clc
  adc #16
  tay
  lda [gsrc],y
  sta.w JPB
  lda #8
  sta.w JDOT
@dot:
  lda #0
  sep #$20
  .ACCU 8
  asl.w JPB+1
  rol a
  asl.w JPB
  rol a
  asl.w JPA+1
  rol a
  asl.w JPA
  rol a
  clc
  adc.w JREC
  tax
  lda.l JOIN1+6,x
  lsr a
  rol.w JQA
  lsr a
  rol.w JQA+1
  lsr a
  rol.w JQB
  lsr a
  rol.w JQB+1
  rep #$20
  .ACCU 16
  dec.w JDOT
  bne @dot
  ldx.w JREC
  tya
  clc
  adc.l JOIN1+4,x               ; its place in JOINBUF
  tax
  lda.w JQB
  sta.l JOINBUF,x
  lda.w JQA
  sta.l JOINBUF-16,x
  tya
  sec
  sbc #14
  tay
  dec.w JLINE
  bne @line
  tya
  clc
  adc #16
  tay
  cpy #128                      ; the first cell, then the third
  bne +
  ldy #256
+ cpy #384
  bcs +
  jmp @tile
+
  ldx.w JREC
  lda.l JOIN1+4,x
  clc
  adc #JOINBUF&$FFFF
  pha
  lda.l JOIN1,x
  tax
  pla
  sta.l BLOCKS,x
  lda #$007F
  sta.l BLOCKS+2,x
  ply
@there:
  ldx.w JREC
  lda.l JOIN1+2,x
  rts
JOIN1:                          ; block, set to take, place in JOINBUF; number in the old set -> in the shared one
  .dw $0140, 1, 0
  .db 0, 3, 3, 1, 3, 3, 9, 13, 4, 3, 3, 3, 12, 3, 14, 3
JOIN2:
  .dw $0138, 6, 128
  .db 0, 2, 14, 2, 12, 1, 2, 4, 5, 2, 10, 4, 2, 13, 15, 2
.ENDIF

Nmi:
  rep #$30
  pha
  phx
  phy
  phb
  phd
  lda #DPAGE
  tcd
  phk
  plb
  sep #$20
  .ACCU 8
  lda.w HDMAB                   ; no more music chunks by HDMA (stream.asm) until the next one is set up: the last would go out a second time
  sta $420C
  lda $4210
  lda.w FILMON
  beq +
  jsl FilmNmi
  jmp @out
+
  lda ready
  bne @show
  rep #$20
  .ACCU 16
  lda phase
  cmp #2                        ; loading is no late frame
  beq +
  inc late
+ jmp @out
  .ACCU 8
@show:
  rep #$20
  .ACCU 16
  jsr Flush
  sep #$20
  .ACCU 8
  lda camx
  sta $210D
  lda camx+1
  sta $210D
  lda camy
  sec
  sbc #FIELDTOP+1               ; (the first picture line shows line 1 of the map otherwise)
  sta $210E
  lda camy+1
  sbc #0
  sta $210E
  ldx #0
  stx $2102
  stz $4300
  lda #$04
  sta $4301
  ldx #OAM
  stx $4302
  stz $4304
  ldx #$0220
  jsr Go
  ldx wdman                     ; rows of windows (up to 32 transfers of 8 bytes: both bytes count)
  beq @pictures
  lda #$80
  sta $2115
  ldx #$1801
  stx $4300
  lda #WOUT>>16
  sta $4304
  ldy #0
- ldx.w WDMA,y
  stx $2116
  ldx.w WDMA+2,y
  stx $4302
  ldx.w WDMA+4,y
  stx $4305
  lda #1
  sta $420B
  rep #$20
  .ACCU 16
  tya
  clc
  adc #8
  tay
  cmp wdman
  sep #$20
  .ACCU 8
  bne -
  ldx #0
  stx wdman
@pictures:
.IF BOOK == 2
  jsr TileShow
  jsr WaterShow
.ENDIF
  lda upn                       ; new pictures of 16x16 dots
  beq @colours
  sta upi
  lda #$80
  sta $2115
  ldx #$1801
  stx $4300
  ldy #0
@picture:
  rep #$20
  .ACCU 16
  lda UPQ,y                     ; place * 2 -> $4000 + column * 32 + row * 512 words
  and #$000F
  asl a
  asl a
  asl a
  asl a
  sta uptmp
  lda UPQ,y
  and #$00F0
  asl a
  asl a
  asl a
  asl a
  asl a
  ora uptmp
  ora #$4000
  sta $2116
  clc
  adc #$0100
  sta uptmp
  lda UPQ+2,y
  sta $4302
  lda #64
  sta $4305
  sep #$20
  .ACCU 8
  lda UPQ+4,y
  sta $4304
  lda #1
  sta $420B
  ldx uptmp
  stx $2116
  ldx #64
  stx $4305
  sta $420B
  iny
  iny
  iny
  iny
  iny
  iny
  dec upi
  bne @picture
@colours:
  lda cgnew
  beq +
  stz cgnew
  stz $2121
  ldy #CGBUF&$FFFF
  lda #$7F
  ldx #192
  jsr Colours
  lda #$80
  sta $2121
  ldy #(CGBUF&$FFFF)+256
  lda #$7F
  ldx #256
  jsr Colours
  lda.l CGBUF+192
  sta BACK+8
  sta BACK+13
  lda.l CGBUF+193
  sta BACK+9
  sta BACK+14
+ lda #$80                     ; status area
  sta $2115
  ldy itnew                     ; another item in his hand
  beq +
  ldx #ITVRAM
  lda #ITEMS>>16
  jsr SrcVram
  ldx #128
  jsr Go
  ldx #0
  stx itnew
+
  ldx #$1280
  ldy #PANEL
  lda #$00
  jsr SrcVram
  ldx #$0300
  jsr Go
  lda bright                    ; of the field only
  sta FADE+3
  sta FADE+5
  ldx #Parts                    ; in a house: BG3 too, and no sprites on the panel
  stz $2125
  stz $212E
  lda house
  beq +
  ldx #PartsHouse
  lda #$02
  sta $2125
  lda #$10
  sta $212E
+ stx $4362
  stz ready
  rep #$20
  .ACCU 16
  inc frames
@out:
  sep #$20
  rep #$10
  jsl MsuTick
  jsl StreamTick                ; (a chunk of music takes a sound along)
  jsl SoundSend
  rep #$30
  pld
  plb
  ply
  plx
  pla
  rti
.ENDS

.INCLUDE "logic.asm"
.INCLUDE "native.asm"
.INCLUDE "load.asm"
.INCLUDE "window.asm"
.INCLUDE "panel.asm"
.INCLUDE "menu.asm"
.INCLUDE "map.asm"
.INCLUDE "sound.asm"
.INCLUDE "stream.asm"
.INCLUDE "options.asm"
.INCLUDE "film.asm"
.INCLUDE "unseen.asm"
