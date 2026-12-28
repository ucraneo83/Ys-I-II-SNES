; Cutscenes: lists of transfers made by tools/conv_film.py from recordings of the original, packed by film_pack.py (the form is described there). While a film runs, FilmUnpack fills
; bank $7F, round and round, and the vertical blank works the records off (FilmNmi). Video memory: map of BG1 at $0000 (64x64), its tiles at $2000, sprites (16x16) at $6000.
.DEFINE HDMAB   $1B7C           ; HDMA channels that are always on ($F0 in the game, $E0 here); stream.asm adds its own
.DEFINE FILMON  $1B7D           ; a film runs
.DEFINE FILMV   $1B80           ; its variables (in the game: options.asm), direct page $1B00
.DEFINE FRD     $80             ; in bank $7F: the next record,
.DEFINE FWR     $82             ; and where unpacking goes on
.DEFINE FWAIT   $84             ; pictures until the next record
.DEFINE FCNT    $86
.DEFINE FEND    $87
.DEFINE FPAD    $88
.DEFINE FTMP    $8A
.DEFINE FSRC    $8C             ; the packed film: address, bank, and the number of the bank in FILMBANK
.DEFINE FSBK    $8E
.DEFINE FBNK    $90
.DEFINE FTOK    $92
.DEFINE FLEN    $94
.DEFINE FBUF    $96             ; which of the two places for HDMA tables is on ($7E2000, $7E2100)
.DEFINE FDAT    $98             ; the record's data
.DEFINE FDST    $9A             ; an entry: where to, size
.DEFINE FSIZ    $9C
.DEFINE FNXT    $9E             ; the record after this one, and the pictures until then
.DEFINE FNWT    $A0
.DEFINE FENT    $A2
.DEFINE FNTM    $A4             ; (the interrupt has a scratch place of its own)
.DEFINE FNUM    $A8             ; which film (Ys II)
.DEFINE FDBK    $A6             ; the bank that is unpacked to
.DEFINE FPSE    $AA             ; the title: it waits
.DEFINE FQCK    $AB             ; somebody is in a hurry: no waiting, as many records as fit into a vertical blank
.DEFINE FTIM    $AC             ; how long it has waited
.DEFINE FSUM    $AE             ; what this vertical blank has done already
.DEFINE TROW    $B0             ; 0 Beginning, 1 Continue, 2 our line: the steps of the people
.DEFINE TLST    $B1             ; the word before that
.DEFINE TPHS    $B2             ; the chosen one gets brighter and darker
.DEFINE TPAD    $B4
.DEFINE TNEW    $B6
.DEFINE TCNT    $B8
.DEFINE FKEEP   $BA             ; the opening ran to its end: its music goes on, the title's theme follows
.DEFINE FMVN    $001BF0         ; mvn from the bank of the moment to that, rtl
.BASE $A0
.BANK 5 SLOT 0
.SECTION "film" SEMIFREE
.INCLUDE "film.inc"             ; FILMTAB: first bank of every film as a number in FILMBANK; FILMBANK: the banks
.ACCU 8
.INDEX 16
.DEFINE BOOT    $7FFFF0         ; kept over a restart: "YS", then the film to begin with (0 = the opening). $7FFFF4 = $A5: none (the tests)
Films:                          ; from Start: the cutscene for this moment
  lda.l BOOT+4
  cmp #$A5
  bne +
  jmp @no
+ lda.l BOOT
  cmp #$59
  bne @opening
  lda.l BOOT+1
  cmp #$53
  bne @opening
  lda.l BOOT+2
  bra @play
@opening:
  lda #0
  sta.l BOOT+3
@play:
@again:
  tax
  lda.l BOOT+3                  ; a film uses all of this bank for its data: what comes after it waits on the stack
  pha
  txa
  pha
  lda #0
  sta.l BOOT                    ; RESET during a film: from the opening again
.IF BOOK == 2
  lda 1,s
  jsl FilmPlay
  pla
  cmp #2                        ; the ending: the names of its makers follow
  bne @after
  lda #3
.ELSE
  pla
.ENDIF
  jsl FilmPlay
.IF BOOK == 2
@after:
.ENDIF
  pla
  cmp #'N'                      ; the beginning of a new game: that follows now. After everything else comes the title
  beq @game
  jsl SaveCheck                 ; is there a game to continue?
  beq +
  lda #1
+ eor #1
  sta.w NOSAVE
  stz.w NOSAVE+1
  jsl OptLoad
  lda #TITLEF
  jsl FilmPlay
  cmp #0
  bne +
  lda #0                        ; nobody was there: the opening again
  sta.l BOOT+3
  bra @again
+ sta.l BOOT+5
  lda #0
  sta.l BOOT+3
  sta.l BOOT+4
  bra @done
@game:
  sta.l BOOT+3
  lda #0
  sta.l BOOT+4
  bra +
@no:
  lda #0
+ lda #0
  sta.l BOOT+5
@done:
  lda #0
  sta.l BOOT
  lda #$F0
  sta.w HDMAB
  rtl
FilmGo:                         ; A = number of the film, X (low byte) = 'N': then a new game. Starts the machine anew and plays it; comes back only in the tests (BOOT+4)
  pha
  lda.l BOOT+4
  cmp #$A5
  beq @no
  pla
  sta.l BOOT+2
  txa
  sta.l BOOT+3
  lda #$59
  sta.l BOOT
  lda #$53
  sta.l BOOT+1
  jml Restart
@no:
  pla
  rtl
FilmPlay:                       ; (from the title: A = 1 Continue, 2 Beginning, 0 nobody pressed a button) A = number of the film; from Start: picture off, no interrupts, data bank $80, 8-bit A, 16-bit X and Y. Comes back the same way
  phd
  pea $1B00
  pld
  sta.b FNUM
  sta.b FTMP
  stz.b FPSE
  stz.b FQCK
  stz.b FTMP+1
  rep #$20
  .ACCU 16
  lda.b FTMP
  asl a
  tax
  asl a
  tax
  lda.l FILMTAB,x
  sta.b FBNK
  lda.l FILMTAB+2,x
  sta.b FSRC
  stz.b FRD
  stz.b FWR
  stz.b FBUF
  lda #$7F54                    ; mvn, to bank $7F
  sta.l FMVN
  lda #$6B7F                    ; from bank $7F (for now), rtl
  sta.l FMVN+2
  sep #$20
  .ACCU 8
  lda #$7F
  sta.b FDBK
  jsr FilmBank
  stz.b FEND
  ldx #1
  stx.b FWAIT
  lda #$FF                      ; whatever is held now does not count: the START of the menu would end it at once
  sta.b FPAD
  stz.b FPAD+1
  ldx #$FFFF
  stx.b TPAD
  lda #$21                      ; BG2 has cells of 16x16 dots
  sta $2105
  lda #$03
  sta $2107
  lda #$10                      ; and shows the pictures of the sprites, where a picture has more than 128 of them: map at $1000
  sta $2108
  lda #$62
  sta $210B
  stz $210F
  stz $210F
  lda #5                        ; its cells begin at line 10 (SHEETY in conv_film.py)
  sta $2110
  stz $2110
  lda #$20                      ; window 1 is for the colours, and outside of it the picture is black
  sta $2125
  lda #$40
  sta $2130
  stz $2126
  lda #$FF
  sta $2127
  lda #$03
  sta $2101
  stz $212C
  stz $212D
  stz $2115
  ldx #0                        ; nothing in the video memory, no colours, no sprites
  stx $2116
  lda #$80
  sta $2115
  ldx #$1809
  stx $4300
  ldx #FilmZero
  stx $4302
  lda #$A5
  sta $4304
  ldx #0
  stx $4305
  lda #1
  sta $420B
  stz $2121
  ldx #$2208
  stx $4300
  ldx #512
  stx $4305
  lda #1
  sta $420B
  ldx #0
  stx $2102
  ldy #128
- stz $2104
  lda #$F0
  sta $2104
  stz $2104
  stz $2104
  dey
  bne -
  ldy #32
- stz $2104
  dey
  bne -
  ldx #$2C00                    ; HDMA 5: which layers, 6: scrolling; tables lie on the cartridge
  stx $4350
  ldx #FilmOff
  stx $4352
  ldx #$0D03
  stx $4360
  ldx #FilmStill
  stx $4362
  ldx #$2601                    ; 7: the window, first and last dot that are shown; a black bar has none
  stx $4370
  ldx #FilmWide
  stx $4372
  lda #$A5
  sta $4354
  sta $4364
  sta $4374
  lda #$E0
  sta.w HDMAB
- jsr FilmUnpack                ; a good store before it begins
  bcc -
  jsl FilmNmi                   ; the first list is the longest one: while the picture is still off (in a vertical blank its end would be lost)
  lda #$0F
  sta $2100
  lda #1
  sta.w FILMON
- lda $4212
  bpl -
  lda $4210
  lda #$81
  sta $4200
@wait:                          ; everything else happens in the vertical blanks
  jsl SoundMore
  jsr FilmUnpack
  lda $4212
  and #1
  bne @wait
  lda.b FNUM
  cmp #TITLEF
  bne +
  jmp Title
+
  lda $4219                     ; START ends it (pressed now, not held from before)
  pha
  eor.b FPAD
  and 1,s
  and #$10
  sta.b FTMP
  pla
  sta.b FPAD
  lda.b FTMP
  bne @out
  lda.b FEND
  beq @wait
.IF BOOK == 2
  lda.b FNUM                    ; "The End" stays until somebody presses START or B
  cmp #3
  bne @out
  lda $4219
  and #$90
  beq @wait
.ENDIF
@out:
  stz.b TROW                    ; (what it gives back)
  lda.b FTMP                    ; not START, the end of the opening: the CD plays on, the title comes in its time
  ora.b FNUM
  bne FilmOut
  inc.b FKEEP
  bra FilmOut@dark
FilmOut:
  stz.b FKEEP
  lda #$0D
  jsl SongFade
@dark:
  lda #$0F                      ; the picture fades in 32 pictures
- pha
  jsr FilmFrame
  jsr FilmFrame
  pla
  sta $2100
  dec a
  bne -
  lda #$8F
  sta $2100
  stz $4200
  stz $420C
  stz.w FILMON
  lda.b FKEEP
  bne +
  jsl SongPause                 ; (the sound chip takes it with the next vertical blank)
+
  lda.b TROW
  pha
  lda #$F0
  sta.w HDMAB
  ldx #$007F
- stz.w FILMV,x
  dex
  bpl -
  ldx #$2101                    ; the picture registers and the video memory as at the start
- stz.w $0000,x
  stz.w $0000,x
  inx
  cpx #$2134
  bne -
  lda #$80
  sta $2115
  ldx #0
  stx $2116
  ldx #$1809
  stx $4300
  ldx #FilmZero
  stx $4302
  lda #$A5
  sta $4304
  ldx #0
  stx $4305
  lda #1
  sta $420B
  pla
  pld
  rtl
Title:                          ; the title's own rules, from the loop of FilmPlay
  jsr TitlePad
  lda.b FEND
  bne @menu
  lda.b TNEW                    ; START, A, B (X, Y): on. While it is still being built: quickly
  and #$C0
  sta.b FTMP
  lda.b TNEW+1
  and #$D0
  ora.b FTMP
  beq @quiet
  lda.b FPSE
  bne +
  lda #1
  sta.b FQCK
+ stz.b FPSE
  lda #$0D                      ; the theme, if it plays, fades
  jsl SongFade
  bra @back
@quiet:
  lda.b FPSE
  beq @back
  ldx.b FTIM
  cpx #2190                     ; as on the console: then the opening again
  bcc @back
  stz.b TROW
  jmp FilmOut
@back:
  jmp FilmPlay@wait
@menu:
  jsl SongPause                 ; the menu is silent, as on the console
  lda.w NOSAVE
  eor #1
  sta.b TROW
  sta.b TLST
  stz.b TPHS
@loop:
- lda $4212
  bmi -
- lda $4212
  bpl -
  jsr TitleShow
  inc.b TPHS
  jsl SoundMore
- lda $4212
  and #1
  bne -
  jsr TitlePad
  lda.b TNEW+1
  bit #$20                      ; SELECT: the next one
  bne @next
  bit #$04                      ; down
  bne @down
  bit #$08                      ; up
  bne @up
  lda.b TROW
  cmp #2
  beq @steps
  lda.b TNEW+1
  bit #$02                      ; left
  bne @left
  bit #$01                      ; right
  bne @right
  and #$90
  sta.b FTMP
  lda.b TNEW
  and #$80
  ora.b FTMP
  beq @loop
  lda #2                        ; 1 Continue, 2 Beginning
  sec
  sbc.b TROW
  sta.b TROW
  jmp FilmOut
@next:
  lda.b TROW
  inc a
  cmp #1
  bne +
  clc
  adc.w NOSAVE
+ cmp #3
  bcc @set
@left:
  lda #0
  bra @set
@right:
  lda.w NOSAVE
  bne @loop
  lda #1
@set:
  sta.b TROW
  cmp #2
  beq @loop
  sta.b TLST
@bright:
  lda #$20                      ; a word that has just been chosen is bright
  sta.b TPHS
  bra @loop
@down:
  lda #2
  sta.b TROW
  bra @bright
@up:
  lda.b TLST
  bra @set
@steps:
  lda.b TNEW+1
  and #$93
  sta.b FTMP
  lda.b TNEW
  and #$80
  ora.b FTMP
  beq +
  jsl OptSteps
+ jmp @loop
TitlePad:                       ; -> TNEW = the buttons that are pressed now and were not before
- lda $4212                     ; not while the pads are being read: half a reading looks like buttons let go and pressed again
  and #1
  bne -
  ldx $4218
  lda $4212
  and #1
  bne -
  rep #$20
  .ACCU 16
  txa
  pha
  eor.b TPAD
  and 1,s
  sta.b TNEW
  pla
  sta.b TPAD
  sep #$20
  .ACCU 8
  rts
TitleShow:                      ; in the vertical blank: the colours of the state it is in
  lda.b TPHS                    ; 16 pictures each: dark, middle, bright, middle
  lsr a
  lsr a
  lsr a
  lsr a
  and #3
  cmp #3
  bne +
  lda #1
+ clc
  adc.b TROW
  adc.b TROW
  adc.b TROW
  ldx #0
  xba
  lda.w CALM
  beq +
  xba
  clc
  adc #9
  xba
+ lda #0
  xba
  asl a
  tax
  rep #$20
  .ACCU 16
  lda.l TITLEST,x
  tax
  sep #$20
  .ACCU 8
  phb
  lda #$A5
  pha
  plb
  ldy #0
- lda.w TITLEIX,y
  sta.l $002121
  lda.w $0000,x
  sta.l $002122
  lda.w $0001,x
  sta.l $002122
  inx
  inx
  iny
  cpy #TITLEN
  bne -
  plb
  rts
FilmFrame:                      ; waits for one vertical blank
- lda $4212
  bmi -
- lda $4212
  bpl -
  rts
FilmZero:
  .db 0
FilmOff:
  .db 1, 0, 0
FilmWide:
  .db 1, 0, 255, 0
FilmStill:
  .db 1, 0, 0, 0, 0, 0

AreaUnpack:                     ; from LoadArea: A = number of the area, 8-bit A, 16-bit X and Y -> $7E:8000-FFFF. (The variables are those of the calm steps: they begin anew)
  phb
  phd
  pea $1B00
  pld
  rep #$20
  .ACCU 16
  and #$00FF
  asl a
  asl a
  tax
  lda.l AREATAB,x
  sta.b FBNK
  lda.l AREATAB+2,x
  sta.b FSRC
  lda #$8000
  sta.b FWR
  lda #$7E54                    ; mvn, to bank $7E
  sta.l FMVN
  lda #$6B7E
  sta.l FMVN+2
  sep #$20
  .ACCU 8
  lda #$7E
  sta.b FDBK
  jsr FilmBank
- jsr FilmToken
  ldx.b FWR                     ; 32 KB: it comes round to 0
  bne -
  ldx #$007F
- stz.b $80,x
  dex
  bpl -
  pld
  plb
  rtl
FilmBank:                       ; 8-bit A: the bank with number FBNK
  ldx.b FBNK
  lda.l FILMBANK,x
  sta.b FSBK
  rts
FilmUnpack:                     ; one token; 8-bit A, 16-bit X and Y, direct page $1B00. Carry = there is enough in store
  rep #$20
  .ACCU 16
  lda.b FWR
  sec
  sbc.b FRD
  cmp #30000
  sep #$20
  .ACCU 8
  bcc FilmToken
  rts
FilmToken:
  phb
  lda.b FSBK
  pha
  plb                           ; the packed film
  ldx.b FSRC
  lda.w $0000,x
  inx
  sta.b FTOK
  lsr a
  lsr a
  lsr a
  lsr a
  jsr FilmLen
  ldy.b FLEN
  beq @back
  lda.b FSBK                    ; bytes as they are
  sta.l FMVN+2
  ldy.b FWR
  rep #$20
  .ACCU 16
  lda.b FLEN
  dec a
  jsl FMVN
  sty.b FWR
  sep #$20
  .ACCU 8
  lda.b FSBK
  pha
  plb
@back:                          ; how far back
  rep #$20
  .ACCU 16
  lda.w $0000,x
  inx
  inx
  sta.b FTMP
  sep #$20
  .ACCU 8
  ldy.b FTMP
  bne @copy
  stx.b FSRC
  lda.b FTOK
  bne @end
  ldx.b FBNK                    ; the bank is over
  inx
  stx.b FBNK
  ldx #$8000
  stx.b FSRC
  jsr FilmBank
  bra @end
@copy:
  lda.b FTOK
  and #$0F
  jsr FilmLen
  stx.b FSRC
  lda.b FDBK
  sta.l FMVN+2
  rep #$20
  .ACCU 16
  ldy.b FWR
  tya
  sec
  sbc.b FTMP
  tax
  lda.b FLEN
  clc
  adc #3                        ; at least 4, less 1
  jsl FMVN
  sty.b FWR
  sep #$20
  .ACCU 8
@end:
  plb
  clc
  rts
FilmLen:                        ; A = half a byte of the token, X = what follows -> FLEN
  sta.b FLEN
  stz.b FLEN+1
  cmp #15
  bne +
- lda.w $0000,x
  inx
  pha
  clc
  adc.b FLEN
  sta.b FLEN
  lda.b FLEN+1
  adc #0
  sta.b FLEN+1
  pla
  inc a
  beq -
+ rts

FilmWord:                       ; the word at X in bank $7F -> B and A, X + 2. 8-bit A (a word may lie across the seam of the bank)
  lda.l $7F0000,x
  inx
  xba
  lda.l $7F0000,x
  inx
  xba
  rts
FilmNmi:                        ; from the vertical blank: 8-bit A, 16-bit X and Y, data bank $80
  phd
  pea $1B00
  pld
  lda.b FPSE
  beq +
  ldx.b FTIM
  inx
  stx.b FTIM
  bra @no
+ ldx #0
  stx.b FSUM
  ldx.b FWAIT
  beq @no
  dex
  beq @record
  lda.b FQCK
  bne @record
  stx.b FWAIT
@no:
  pld
  rtl
@record:
  ldx.b FRD
  jsr FilmWord                  ; its length: is it all there?
  rep #$20
  .ACCU 16
  sta.b FNTM
  clc
  adc.b FRD
  sta.b FNXT
  lda.b FWR
  sec
  sbc.b FRD
  cmp.b FNTM
  sep #$20
  .ACCU 8
  bcc @no                       ; not yet: again with the next picture
  lda.l $7F0000,x
  inx
  sta.b FCNT
  lda.b FQCK
  beq @fits
  phx                           ; in a hurry: does this one fit in, too? An entry takes about as long as 256 bytes
  rep #$20
  .ACCU 16
  lda.b FCNT-1
  and #$FF00
  clc
  adc.b FNTM
  adc.b FSUM
  ldx.b FSUM
  beq +
  cmp #5000
  bcc +
  sep #$20
  .ACCU 8
  plx
  bra @no
+ sta.b FSUM
  sep #$20
  .ACCU 8
  plx
@fits:
  jsr FilmWord
  rep #$20
  .ACCU 16
  sta.b FNWT
  lda.b FCNT                    ; the data begin behind the entries of 5 bytes
  and #$00FF
  sta.b FDAT
  asl a
  asl a
  adc.b FDAT
  stx.b FDAT
  adc.b FDAT
  sta.b FDAT
  sep #$20
  .ACCU 8
  lda.b FCNT
  bne @entry
  jmp @over
@entry:
  lda.l $7F0000,x               ; kind (times 2)
  inx
  pha
  jsr FilmWord
  rep #$20
  sta.b FDST
  sep #$20
  jsr FilmWord
  rep #$20
  .ACCU 16
  sta.b FSIZ
  stx.b FENT
  sep #$20
  .ACCU 8
  pla
  rep #$20
  .ACCU 16
  and #$00FF
  tax
  lda.b FDST
  jmp (@kinds,x)
@kinds:
  .dw @tiles, @colours, @sprites, @lines, @music, @pictures, @window, @pause
@pause:                         ; the title waits for START
  sep #$20
  .ACCU 8
  lda.b FQCK
  bne +
  inc a
  sta.b FPSE
  ldx #0
  stx.b FTIM
+ jmp @next
  .ACCU 16
@window:                        ; first and last dot of the line that are shown: many scenes of the original are narrower than the screen
  sta $2126
  sep #$20
  .ACCU 8
  jmp @next
  .ACCU 16
@tiles:
  sta $2116
  ldx #$1801
@send:
  stx $4300
  lda.b FSIZ
  sta $4305
  lda.b FDAT
  sta $4302
  sep #$20
  .ACCU 8
  lda #$7F
  sta $4304
  lda #1
  sta $420B
  jmp @next
@colours:
  sep #$20
  .ACCU 8
  sta $2121
  rep #$20
  ldx #$2200
  bra @send
@sprites:
  .ACCU 16
  sta $2102
  ldx #$0400
  bra @send
@pictures:                      ; a 16x16 picture for sprites: two rows of 64 bytes
  sta $2116
  ldx #$1801
  stx $4300
  lda.b FDAT
  sta $4302
  lda #64
  sta $4305
  sep #$20
  .ACCU 8
  lda #$7F
  sta $4304
  lda #1
  sta $420B
  rep #$20
  .ACCU 16
  lda.b FDST
  clc
  adc #$0100
  sta $2116
  lda #64
  sta $4305
  sep #$20
  .ACCU 8
  lda #1
  sta $420B
  bra @next
@music:
  .ACCU 16
  sep #$20
  .ACCU 8
  ldx #3                        ; once
  jsl SongTrack
  bra @next
@lines:                         ; tables for HDMA (layers, scrolling), to the place that is not on
  .ACCU 16
  lda.b FBUF
  eor #$0100
  sta.b FBUF
  ora #$2000
  sta $2181
  inc a                         ; (the first byte is the length of the first table)
  sta $4352
  sep #$20
  .ACCU 8
  stz $2183
  ldx.b FDAT
  lda.l $7F0000,x
  rep #$20
  .ACCU 16
  and #$00FF
  pha
  clc
  adc $4352
  sta $4362
  pla                           ; 2k+1 bytes for k parts, then 5k+1, then the window's 3k+1
  dec a
  sta.b FNTM
  lsr a
  clc
  adc.b FNTM
  adc.b FNTM
  inc a
  adc $4362
  sta $4372
  sep #$20
  .ACCU 8
  lda #$7E
  sta $4354
  sta $4364
  sta $4374
  ldy.b FSIZ
- lda.l $7F0000,x
  sta $2180
  inx
  dey
  bne -
@next:
  .ACCU 8
  rep #$20
  .ACCU 16
  lda.b FDAT
  clc
  adc.b FSIZ
  sta.b FDAT
  sep #$20
  .ACCU 8
  ldx.b FENT
  dec.b FCNT
  beq @over
  jmp @entry
@over:
  ldx.b FNXT
  stx.b FRD
  ldx.b FNWT
  stx.b FWAIT
  bne @end
  lda #1
  sta.b FEND
  bra +
@end:
  lda.b FQCK
  beq +
  jmp @record
+
  pld
  rtl
.ENDS
