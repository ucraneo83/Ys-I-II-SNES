; What the original's logic (translated by port/translate.py) calls instead of the PC-Engine's hardware and BIOS.
; Called with JSL, 8-bit registers, direct page 0, data bank $7E: the original's memory keeps its addresses there.
.DEFINE TMPA    $05F0
.DEFINE TMPX    $05F1
.DEFINE TMPB    $05F2
.DEFINE MASKPTR $05F4           ; place in MASKBUF where the next mask row goes
.DEFINE TRAPPED $05F6           ; not 0: the logic met something that is not there yet
.DEFINE TRAPAT  $05F8           ; the return address
.DEFINE MAPX    $05EE
.DEFINE FTBANK  $05E8
.DEFINE DCX     $05BA
.DEFINE DCY     $05BC
.DEFINE GETA    $05EA
.DEFINE GETX    $05EB
.DEFINE GETP    $05EC
.DEFINE SNDN    $05FB
.DEFINE SONGW   $7F6F40         ; another scene: so many passes to wait for the music that it wants (SongWait)
.DEFINE SONGA   $7F6F41         ; not 0: this is the first music since then
.DEFINE SONGK   $7F6F42         ; 1 = with it came another area (file): if it wants no music, the old one ends, as on the original; within an area it goes on then
.DEFINE SNDQ    $05E0           ; the last 8 sound numbers asked for
.DEFINE SONG    $05FC
.DEFINE PBMAP   $0510           ; program bank for each of the original's page-3 banks (low three bits)
.DEFINE AREABK  $0518
.DEFINE AREAV   $0519
.DEFINE AREAE   $051B
.DEFINE CALLTO  $051D
.DEFINE MASKBUF $7F8000         ; 64 masks of 16x16 dots as 4 tiles
.DEFINE MASKST  $7F6C00         ; per half mask: $7DB6 all covered, $7DAE all open (the original's two patterns), 0 anything else
.IF BOOK == 2
.DEFINE MCOVER $7E18
.DEFINE MOPEN  $7E10
.ELSE
.DEFINE MCOVER $7DB6
.DEFINE MOPEN  $7DAE
.ENDIF
.DEFINE DSF     $05BE           ; first and last lit column of a row in the dark, the column asked for
.DEFINE DSL     $05C0
.DEFINE DSC     $05C2
.DEFINE MASKNEW $0820           ; 1 = this mask has to go to the video memory

.BASE $A0
.BANK 5 SLOT 0
.ORG 0
.SECTION "native" FORCE
.ACCU 8
.INDEX 8
Trap:
  php
  pha
  lda.w TRAPPED
  bne +
  inc.w TRAPPED
  lda 3,s
  sta.w TRAPAT
  lda 4,s
  sta.w TRAPAT+1
  lda 5,s
  sta.w TRAPAT+2
+ pla
  plp
- bra -

Rnd:                            ; the BIOS' random number
  lda.w $224A
  rol a
  rol a
  rol a
  eor.w $2249
  ror a
  php
  lda.w $224A
  eor.w $2249
  sta.w $224A
  lda.w $224B
  eor.w $2249
  sta.w $2249
  plp
  rol.w $2249
  rol.w $224A
  lda.w $224A
  eor.w $2249
  rtl

; --- a byte through a zero page pointer that may point into page 3, where the original has the code's own bank:
; the caller pushes the zero page address, high byte 1 = add Y. The byte comes back in TMPX; registers and flags are kept.
.MACRO GETOWN
  php
  sta.w GETA
  stx.w GETX
  lda 5,s                       ; zero page address
  tax
  rep #$20
  .ACCU 16
  lda.b $00,x
  sta.w GETP
  sep #$20
  .ACCU 8
  lda 6,s
  beq +
  tya
  clc
  adc.w GETP
  sta.w GETP
  bcc +
  inc.w GETP+1
+ rep #$10
  .INDEX 16
  ldx.w GETP
  lda.w GETP+1
  and.b #$E0
  cmp.b #$60
  beq @own
  lda.w $0000,x
  bra @have
.ENDM
.MACRO GETEND
@have:
  sta.w TMPX
  sep #$10
  .INDEX 8
  ldx.w GETX
  lda 4,s                       ; close the gap of the parameter: flags and return address two bytes up
  sta 6,s
  lda 3,s
  sta 5,s
  lda 2,s
  sta 4,s
  lda 1,s
  sta 3,s
  lda.w GETA
  plp
  plp
  plp
  rtl
.ENDM
Get82:
 GETOWN
@own:
  lda.l IMG82-$6000,x
 GETEND
Get86:
 GETOWN
@own:
  lda.w $8000,x
 GETEND

Mul8:                           ; $FC,$FD = $F8 * $FA
  lda.b $F8
  sta.l $004202
  lda.b $FA
  sta.l $004203
  nop
  nop
  nop
  lda.l $004216
  sta.b $FC
  lda.l $004217
  sta.b $FD
  rtl

Div16:                          ; $F8,$F9 / $FA,$FB -> $FC,$FD, the rest in $FE,$FF; by 0: 0
  rep #$30
  .ACCU 16
  .INDEX 16
  pha
  phx
  lda.b $FA
  bne +
  sta.b $FC
  bra @end
+ cmp.w #$0100
  bcs @long
  lda.b $F8                     ; a divisor of 8 bits: the console's own divider (nobody uses it in an interrupt)
  sta.l $004204
  sep #$20
  .ACCU 8
  lda.b $FA
  sta.l $004206
  rep #$20                      ; it takes 16 cycles
  .ACCU 16
  nop
  nop
  nop
  nop
  nop
  nop
  nop
  lda.l $004214
  sta.b $FC
  lda.l $004216
  sta.b $FE
  bra @end
@long:
  lda.b $F8
  sta.b $FC
  stz.b $FE
  ldx.w #16
- asl.b $FC
  rol.b $FE
  lda.b $FE
  sec
  sbc.b $FA
  bcc +
  sta.b $FE
  inc.b $FC
+ dex
  bne -
@end:
  plx
  pla
  sep #$30
  .ACCU 8
  .INDEX 8
  rtl

Sound:                          ; A = number; keeps X and Y
  phx
  pha
  lda.w SNDN
  inc a
  and.b #7
  sta.w SNDN
  tax
  pla
  sta.w SNDQ,x
  plx
  rtl
; Music in another scene. On the original a new area makes the drive read: silence, and every piece begins again; between scenes of one area (field and village) the old piece fades and goes on from there on the way back.
; Here (the maintainer's rule) it is the same everywhere: the same piece simply goes on; for another one the old one is silent at once and the new one begins from its beginning. So the old one plays until the scene has
; said what it wants
SongScene:                      ; $7CA5 (Ys II $7F04), every change of scene, before its music is asked for
  lda #45
  sta.l SONGW
  lda #0
  sta.l SONGK
  rtl
SongWait:                       ; once per pass, 8 bits, data bank $7E: the scene did not want any
  lda.l SONGW
  beq +
  dec a
  sta.l SONGW
  bne +
  lda.l SONGK
  beq +
  stz.w $319A
  stz.w $319B
  lda #$81
  jsl Sound
  jmp SongPause
+ rtl
Song:                           ; $5CDE: A = number of the music: below $30 a track of the disc, else chip music + $30
  pha
  lda.l SONGW
  sta.l SONGA
  lda #0
  sta.l SONGW
.IF BOOK == 2                   ; rooms behind stairs within a scene (the priests', the ice caves'): the chip's music 8 and 12 belong to them alone. In and out again counts as another scene
  lda.w $319A
  beq ++
  cmp #$30
  lda 1,s
  bcc +
  cmp #$30                      ; out of the room: the disc again
  bcs ++
  lda.w $319A
+ cmp #$38
  beq +
  cmp #$3C
  bne ++
+ lda #1
  sta.l SONGA
++
.ENDIF
  lda.l SONGA
  beq +
  lda 1,s
  cmp #$30
  bcc +
  cmp.w $319A                   ; the sound chip's own, and the same as in the area before: it goes on
  bne +
  pla
  rtl
+ jsl SongEnd
  pla
  sta.w $319A
  cmp #$30
  bcc ++
  pha
  lda.l SONGA
  beq +
  lda.w $319C
  bne +
  jsl SongPause                 ; the disc is silent at once
+ pla
  sec
  sbc #$30
  jmp Sound
++
  pha
  lda.l SONGA
  beq +
  lda #$81                      ; the sound chip's own music as well
  jsl Sound
+ pla
  pha
  lda.w $319C                   ; (a track that is played once goes on)
  beq +
  pla
  rtl
+ pla
  cmp.w $319B                   ; the same one: it goes on, at full volume (an area's code can clear $319B: then it shall begin again)
  sta.w $319B
  bne SongRepeat
  cmp.w MSUTRK                  ; (something else was played meanwhile, or it was stopped: it has to begin again)
  bne SongRepeat
  lda #0
  jmp SongFade
SongRepeat:                     ; $4242: A = track, again and again
  sta.w SONG
  lda #3
  bra SongGo
SongTrack:                      ; $4244: A = track, X = 1: again and again, 3: once
  sta.w SONG
  txa
  dec a
  beq +
  lda #1
  bra SongGo
+ lda #3
  bra SongGo
VoicePlay:                      ; speech from the disc: A = number of the file
  sta.w SONG
  lda #1
SongGo:                         ; A = 1: once, 3: again and again
  pha
  lda.w MSUON
  bne @msu                      ; (a name of its own: 2026-12-31 a + of the lines below caught this jump, and every start with an MSU-1 crashed)
  lda.w SONG                    ; without MSU-1: from the cartridge (StreamTick)
  sta.w MSUTRK
  pla
  sta.w STRCTL
  lda.l SONGA                   ; in a new area the old piece stops first ($94): in Ys II the area's sounds come before the new one
  beq +
  lda #$94
+ sta.w STRCMD
  lda #1
  sta.w STRNEW
  rtl
@msu:
  lda #0
  sta.w MSUCTL                  ; (the vertical blank leaves it alone now)
  lda.w SONG
  sta.w MSUTRK
  sta.l $002004
  lda #0
  sta.l $002005
  jsr SongFull
  lda.w CARTNOW                 ; does the cartridge play? it has to stop
  beq +
  lda #2
  sta.w CARTNOW
  lda #$91
  sta.w STRCMD
  lda #0
  sta.w STRNEW
  sta.w STRACT
+ pla
  sta.w STRCTL
  sta.w MSUCTL                  ; begins as soon as the file is there (MsuTick)
  rtl
SongFull:
  pha
  lda #$93
  sta.w STRCMD
  pla
  php
  rep #$20
  .ACCU 16
  pha
  lda #0
  sta.w MSUFADE
  lda #MSUFULL<<8
  sta.w MSUVOL
  pla
  plp
  .ACCU 8
  rts
SongPause:                      ; the disc stops where it is
VoiceStop:
  lda #0
  sta.w MSUCTL
  lda #$94
  sta.w STRCMD
  lda #0
  sta.w STRNEW
  sta.l $002007
  lda.w MSUTRK
  ora #$80                      ; (stopped: if this music is wanted again, it has to begin again)
  sta.w MSUTRK
  rtl
SongResume:                     ; $4265: goes on from there
  jsr SongFull
  lda #$95
  sta.w STRCMD
  lda.w MSUTRK
  and #$7F
  sta.w MSUTRK
  lda.w MSUON
  beq +
  lda.w CARTNOW
  bne +
  lda #1
  sta.w MSUCTL
+ rtl
VoiceState:                     ; 0 = nothing plays
  lda #0
  rtl
SongEnd:                        ; $5D04: the music fades
  lda.w $319A
  bne +
  rtl
+ stz.w $319A
  cmp #$30
  bcc +
  lda #$89
  jmp Sound
+ lda.w $319C
  beq +
  rtl
+ lda #$0D
SongFade:                       ; the console's fades: bit 3 = fade (else full volume), bit 2 = in 2.5 seconds (else 6), bit 1 = speech (else music)
  pha
  and #8
  bne +
  pla
  jsr SongFull
  rtl
+ lda.w MSUTRK
  cmp #$60                      ; what is playing: speech from $60 on
  lda #0
  rol a
  asl a
  eor 1,s
  and #2
  bne @other
  pla
  and #4
  php
  beq +
  lda #212                      ; (for the sound chip: 124 * 256 in 2.5 or 6 seconds)
  bra ++
+ lda #88
++ sta.w STRPAR
  lda #$92
  sta.w STRCMD
  plp
  php
  rep #$20
  .ACCU 16
  beq +
  lda #MSUFULL*256/150
  bra ++
+ lda #MSUFULL*256/360
++ sta.w MSUFADE
  plp
  .ACCU 8
  rtl
@other:
  pla
  rtl
; --- the area's own code (bank $86). Its table V: 15 calls of 4 bytes (jsr, rtl), one rts, then the events E (original address, ours)
Area_7F00:
  php
  pha
  lda.b #0
  bra AreaCall
Area_7F03:
  php
  pha
  lda.b #4
  bra AreaCall
Area_7F06:
  php
  pha
  lda.b #8
  bra AreaCall
Area_7F09:
  php
  pha
  lda.b #12
  bra AreaCall
Area_7F0C:
  php
  pha
  lda.b #16
  bra AreaCall
Area_7F0F:
  php
  pha
  lda.b #20
  bra AreaCall
Area_7F12:
  php
  pha
  lda.b #24
  bra AreaCall
Area_7F15:
  php
  pha
  lda.b #28
  bra AreaCall
Area_7F18:
  php
  pha
  lda.b #32
  bra AreaCall
Area_7F1B:
  php
  pha
  lda.b #36
  bra AreaCall
Area_7F1E:
  php
  pha
  lda.b #40
  bra AreaCall
Area_7F21:
  php
  pha
  lda.b #44
  bra AreaCall
Area_7F24:
  php
  pha
  lda.b #48
  bra AreaCall
Area_7F27:
  php
  pha
  lda.b #52
  bra AreaCall
Area_7F2A:
  php
  pha
  lda.b #56
  bra AreaCall
AreaCall:                       ; A = place in the table; the caller's P and A are on the stack
  clc
  adc.w AREAV
  sta.w CALLTO
  lda.b #0
  adc.w AREAV+1
  sta.w CALLTO+1
  lda.w AREABK
  sta.w CALLTO+2
  pla
  plp
  jml [CALLTO]
AreaEvent:                      ; the routine at the original's address $44,$45; registers go in as they are
  pea $0000                     ; room for its return address: the rtl of the first call
  php
  pha
  phx
  phy
  lda.w AREABK
  sta.w CALLTO+2
  phb
  pha
  plb
  rep #$30
  .ACCU 16
  .INDEX 16
  lda.l $7E0000+AREAV
  clc
  adc.w #2
  sta 6,s
.IF BOOK == 2
  adc.w #46                     ; the rts behind the table (12 entries in Ys II), in case there is no such event
.ELSE
  adc.w #58                     ; the rts behind the table (15 entries), in case there is no such event
.ENDIF
  sta.l $7E0000+CALLTO
  lda.l $7E0000+AREAE
  tax
- lda.w $0000,x
  beq @go
  cmp.b $44
  beq @found
  inx
  inx
  inx
  inx
  bra -
@found:
  lda.w $0002,x
  sta.l $7E0000+CALLTO
@go:
  sep #$30
  .ACCU 8
  .INDEX 8
  plb
  ply
  plx
  pla
  plp
  jml [CALLTO]
AreaIn:                         ; A = file number of the area; carry = there is no code for it
  sta.w TMPB
  rep #$10
  .INDEX 16
  ldx.w #0
- lda.l AREAS,x
  beq @none
  cmp.w TMPB
  beq @found
  inx
  inx
  inx
  inx
  inx
  inx
  bra -
@found:
  lda.l AREAS+1,x
  sta.w AREAV
  lda.l AREAS+2,x
  sta.w AREAV+1
  lda.l AREAS+3,x
  sta.w AREABK
  sta.w PBMAP+6
  lda.l AREAS+4,x
  sta.w AREAE
  lda.l AREAS+5,x
  sta.w AREAE+1
  lda.b #$A1
  sta.w PBMAP+1
  inc a
  sta.w PBMAP+2
  sep #$10
  clc
  rtl
@none:
  sep #$10
  .INDEX 8
  sec
  rtl

; --- the tile of a map cell. MapFirst: X, Y = cells from the camera (signed); MapNext: the cell is in $56-$59.
MapFirst:
  cpx.b #$E0
  bcs +
  cpx.b #$38
  bcs @outside
+ cpy.b #$F0
  bcs +
  cpy.b #$20
  bcs @outside
+ phx
  lda.b #$01
  trb.b $4F
  rep #$30
  .ACCU 16
  .INDEX 16
  txa
  cmp.w #$0080
  bcc +
  ora.w #$FF00
+ clc
  adc.b $63
  sta.b $56
  lda.b $4E                     ; a ring has 256 cells
  bit.w #$0008
  beq +
  lda.b $56
  and.w #$00FF
  sta.b $56
+ tya
  cmp.w #$0080
  bcc +
  ora.w #$FF00
+ clc
  adc.b $65
  sta.b $58
  jsr MapCell
  sep #$30
  .ACCU 8
  .INDEX 8
  plx
  ora.b #0
  rtl
@outside:
  lda.b #$01
  tsb.b $4F
MapOut:
  lda.w $2C5B
  rtl
MapNext:                        ; keeps X and Y
  lda.b $4F
  lsr a
  bcs MapOut
  phx
  phy
  rep #$30
  .ACCU 16
  .INDEX 16
  jsr MapCell
  sep #$30
  .ACCU 8
  .INDEX 8
  ply
  plx
  ora.b #0
  rtl
.ACCU 16
.INDEX 16
MapCellAt:                      ; A, Y = cell; leaves with 16-bit A
  sta.w MAPX
  tya
  jsr MapCellY
  rep #$20
  rts
MapCell:                        ; the cell in $56-$59; leaves with 8-bit A
  lda.b $56
  sta.w MAPX
  lda.b $58
MapCellY:
  cmp.w DPAGE+maph
  bcs @out
  asl a
  tax
  lda.w ROWLO,x
  sta.w DPAGE+mptr
  lda.w ROWBK,x
  sta.w DPAGE+mptr+2
  lda.w MAPX
  ldx.w DPAGE+ring
  beq +
  and.w #$00FF
+ cmp.w DPAGE+mapw
  bcs @out
  tay
  phd
  lda.w #DPAGE
  tcd
  sep #$20
  .ACCU 8
  lda [mptr],y
  pld
  rts
@out:
  sep #$20
  lda.w $2C5B
  rts

; --- the masks. The original's video address of a mask is its number * 64 words behind page $364A.
.ACCU 8
.INDEX 8
.DEFINE MWA     $1B28            ; MaskPair: a window lies over the first cell, over the second (its word there, else 0)
.DEFINE MWB     $1B2A
MaskPair:                       ; $81:7B1C as a whole: what covers somebody in the cell $3A,$3B and the one to its right -> 8 lines of his mask. Carry clear: not done (a house, or a window with
  lda.w WOPEN                   ; something else than words that cover everything)
  bne @window
@usual:
  phd
  rep #$30
  .ACCU 16
  .INDEX 16
  stz.w MWA
  stz.w MWB
  bra @go
@not16:
  sep #$30
  .ACCU 8
  .INDEX 8
@not:
  clc
  rtl
@window:                        ; words of $E000 and more cover everything (81:7B2B); 0 = here is no window, the map shows
  lda.w DPAGE+house
  bne @not
  lda.b $3B
  cmp #WROWS
  bcs @not
  lda.b $3A
  cmp #47
  bcs @not
  rep #$30
  .ACCU 16
  .INDEX 16
  and.w #$00FF
  asl a
  sta.w MWA
  lda.b $3B
  and.w #$00FF
  xba
  lsr a
  ora.w MWA
  tax
  lda.l WMAP+2,x
  beq +
  cmp.w #$E000
  bcc @not16
+ sta.w MWB
  lda.l WMAP,x
  beq +
  cmp.w #$E000
  bcc @not16
+ sta.w MWA
  phd
@go:
  lda.w #DPAGE
  tcd
  lda.w $003A
  and.w #$00FF
  eor.w #$0080
  clc
  adc.w $0063
  sec
  sbc.w #$0080
  sta.w DCX
  lda.w $003B
  and.w #$00FF
  eor.w #$0080
  clc
  adc.w $0065
  sec
  sbc.w #$0080
  sta.w DCY
  ldx.w DARK
  beq +
  jsl DarkRow+$800000        ; (its bank in the fast part of the ROM)
  lda.w DCY
+ cmp.b maph
  bcs @below
  asl a
  tax
  lda.w ROWLO,x
  sta.b mptr
  lda.w ROWBK,x
  sta.b mptr+2
  lda.w MWA
  bne +
  lda.w DCX
  jsr @side
  bra ++
+ jsr @full
++ sta.w $0010
  lda.w MWB
  bne +
  lda.w DCX
  inc a
  jsr @side
  bra @have
+ jsr @full
@have:
  sta.w $0012
  sep #$30
  .ACCU 8
  .INDEX 8
  pld
  jsl MaskRow
  sec
  rtl
  .ACCU 16
  .INDEX 16
@below:                         ; outside the map
  lda.w MWA
  ora.w MWB
  bne @both                     ; (a window over that: once more, cell by cell)
  lda.w DCX
  sta.w DSC
  jsr @out
  sta.w $0010
  inc.w DSC
  jsr @out
  bra @have
@both:
  sep #$30
  .ACCU 8
  .INDEX 8
  pld
  clc
  rtl
  .ACCU 16
  .INDEX 16
@side:                          ; column A -> A = where its 8 lines are; $70 = the marks that all covering tiles have
  sta.w DSC
.IF BOOK == 2
  jsl UHidden                   ; a room that he cannot see covers everybody
  bcc +
  jmp @full
+
.ENDIF
  ldx.b ring
  beq +
  and.w #$00FF
+ cmp.b mapw
  bcs @out
  tay
  lda [mptr],y
  bra @tile
@out:
  lda.w $2C5B
@tile:
  and.w #$00FF
  ldx.w DARK
  bne @dark
@lit:
  cmp.w $005D                   ; from this tile on: covers everything
  bcs @full
  tay
  clc
  adc.w $0052
  tax
  sep #$20
  .ACCU 8
  lda.w $0000,x
  pha
  and.b #7
  cmp.w $365C                   ; how high it covers, against the row of his body
  pla
  bcc @open
  and.w $0070
  sta.w $0070
  rep #$20
  .ACCU 16
  tya
  asl a
  asl a
  asl a
  clc
  adc.w $2C55
  rts
@open:
  rep #$20
  lda.w #MOPEN
  rts
@dark:
  cmp.w DARKT
  bcc @lit
  tay
  lda.w DSC
  sec
  sbc.w DSF
  bmi @full
  lda.w DSL
  sec
  sbc.w DSC
  bmi @full
  tya
  bra @lit
@full:
  lda.w #$0010
  trb.w $0070
  lda.w #MCOVER
  rts
.ACCU 8
.INDEX 8
MaskCells:                      ; tiles of the cell $3A,$3B from the camera and the one to its right, as video map words
  lda.w WOPEN
  beq @both
  lda.b $3A
  ldx.b #0
  jsr @cell
  lda.b $3A
  inc a
  ldx.b #2
  jsr @cell
  rtl
@both:                          ; the usual case, no window: one row, two columns
  rep #$30
  .ACCU 16
  .INDEX 16
  lda.b $3B
  and.w #$00FF
  eor.w #$0080
  sec
  sbc.w #$0080
  clc
  adc.b $65
  sta.w DCY
  lda.b $3A
  and.w #$00FF
  eor.w #$0080
  sec
  sbc.w #$0080
  clc
  adc.b $63
  sta.w DCX
  ldx.w DARK
  beq @row
  jsl DarkRow+$800000        ; (its bank in the fast part of the ROM)
@row:
  lda.w DCY
  cmp.w DPAGE+maph
  bcs @below
  asl a
  tax
  lda.w ROWLO,x
  sta.w DPAGE+mptr
  lda.w ROWBK,x
  sta.w DPAGE+mptr+2
  lda.w DCX
  jsr @one
  sta.w $2DC5
  lda.w DCX
  inc a
  jsr @one
  sta.w $2DC7
  sep #$30
  rtl
@below:
  lda.w DCX
  sta.w DSC
  jsr @out
  sta.w $2DC5
  inc.w DSC
  jsr @out
  sta.w $2DC7
  sep #$30
  rtl
@one:
  sta.w DSC
.IF BOOK == 2
  jsl UHidden
  bcc +
  lda.b $61                     ; the dark cell
  rts
+
.ENDIF
  ldx.w DPAGE+ring
  beq +
  and.w #$00FF
+ cmp.w DPAGE+mapw
  bcs @out
  tay
  phd
  lda.w #DPAGE
  tcd
  lda [mptr],y
  pld
  bra @tile
@out:
  lda.w $2C5B
@tile:
  and.w #$00FF
  ldx.w DARK                    ; in the dark mines a cell without light has colour set 14: that covers everybody
  beq @lit
  cmp.w DARKT
  bcc @lit
  tay
  lda.w DSC
  sec
  sbc.w DSF
  bmi @dark
  lda.w DSL
  sec
  sbc.w DSC
  bmi @dark
  tya
@lit:
  clc
  adc.b $5F
  rts
@dark:
  tya
  ora.w #$E000
  bra @lit
.ACCU 8
.INDEX 8
@cell:
  ldy.w WOPEN                   ; a window open, or a house? then it may be what lies there
  beq @field
  cmp #48
  bcs @field
  ldy.b $3B
  cpy #WROWS
  bcs @field
  sta.w WX
  sty.w WY
  phx
  stz.w WSRC
  jsr WinWord
  plx
  ldy.w WSRC                    ; no window there but the map, and it is dark: then the light decides (without this the enemies in the dark could be seen while a menu was open,
  beq +                         ; and the round edge of the light, which is figures, too, was torn)
  ldy.w DARK
  bne @unlit
.IF BOOK == 2
  ldy.w UON                     ; (the same for rooms that he has not seen yet)
  bne @unlit
.ENDIF
  bra +
@unlit:
  lda.w WX
  bra @field
+ sta.w $2DC5,x
  xba
  sta.w $2DC6,x
  rts
@field:
  phx
  rep #$30
  .ACCU 16
  .INDEX 16
  and.w #$00FF
  cmp.w #$0080
  bcc +
  ora.w #$FF00
+ clc
  adc.b $63
  pha
  lda.b $3B
  and.w #$00FF
  cmp.w #$0080
  bcc +
  ora.w #$FF00
+ clc
  adc.b $65
  tay
  pla
  sta.w DCX
  sty.w DCY
.IF BOOK == 2
  jsl UHidden                   ; a room that he cannot see: the dark cell
  bcc +
  lda.b $61
  bra @have
+
.ENDIF
  jsr MapCellAt
  .ACCU 16
  and.w #$00FF
  ldx.w DARK                    ; in the dark mines a cell without light has colour set 14: that covers everybody
  beq +
  jsl DarkCell+$800000
+ clc
  adc.b $5F
@have:
  sep #$30
  .ACCU 8
  .INDEX 8
  plx
  sta.w $2DC5,x
  xba
  sta.w $2DC6,x
  rts
.ACCU 8
.INDEX 8
MaskAddr:                       ; X:A = video address
  sta.w MASKPTR
  txa
  sec
  sbc.w $364A
  sta.w MASKPTR+1
  rep #$20
  .ACCU 16
  asl.w MASKPTR                 ; 128 bytes each
  sep #$20
  .ACCU 8
  rtl
MaskRow:                        ; 8 lines of 16 dots: ($10) left, ($12) right
  phx
  rep #$30
  .ACCU 16
  .INDEX 16
  lda.w MASKPTR
  cmp.w #$2000
  bcs @skip                     ; (a boss's own ones: not among our 64)
  asl a
  asl a
  asl a
  xba
  and.w #$00FE
  tax
  lda.b $10
  cmp.b $12
  bne @mixed
  cmp.w #MCOVER
  beq @same
  cmp.w #MOPEN
  beq @same
@mixed:
  lda.w #0
  sta.l MASKST,x
  bra @write
@same:                          ; all covered or all open: it often is already (everybody in the dark mines)
  cmp.l MASKST,x
  beq @skip
  sta.l MASKST,x
  bra @write
@skip:
  lda.w MASKPTR
  clc
  adc.w #64
  sta.w MASKPTR
  sep #$30
  plx
  rtl
@write:
  sep #$20
  .ACCU 8
  ldx.w MASKPTR
  ldy.w #0
  lda ($10),y
  sta.l MASKBUF+0,x
  lda ($12),y
  sta.l MASKBUF+32,x
  iny
  lda ($10),y
  sta.l MASKBUF+2,x
  lda ($12),y
  sta.l MASKBUF+34,x
  iny
  lda ($10),y
  sta.l MASKBUF+4,x
  lda ($12),y
  sta.l MASKBUF+36,x
  iny
  lda ($10),y
  sta.l MASKBUF+6,x
  lda ($12),y
  sta.l MASKBUF+38,x
  iny
  lda ($10),y
  sta.l MASKBUF+8,x
  lda ($12),y
  sta.l MASKBUF+40,x
  iny
  lda ($10),y
  sta.l MASKBUF+10,x
  lda ($12),y
  sta.l MASKBUF+42,x
  iny
  lda ($10),y
  sta.l MASKBUF+12,x
  lda ($12),y
  sta.l MASKBUF+44,x
  iny
  lda ($10),y
  sta.l MASKBUF+14,x
  lda ($12),y
  sta.l MASKBUF+46,x
  iny
  jsr MaskNext
  plx
  rtl

MaskFill:                       ; 8 equal lines: A left, X right (for the edge of the light against windows: cells outside of our 64, MaskEdge)
  sta.w TMPA
  lda.w MASKPTR+1
  cmp #$20
  bcc +
  jmp MaskEdge
+ 
  phx
  rep #$30
  .ACCU 16
  .INDEX 16
  lda.w MASKPTR
  asl a
  asl a
  asl a
  xba
  and.w #$00FE
  tax
  lda.w #0
  sta.l MASKST,x
  sep #$20
  .ACCU 8
  ldx.w MASKPTR
  ldy.w #8
- lda.w TMPA
  sta.l MASKBUF,x
  lda 1,s
  sta.l MASKBUF+32,x
  inx
  inx
  dey
  bne -
  jsr MaskNext
  plx
  rtl
; the 20 cells that cover the round edge of the light in the dark mines where a window lies over it: every quarter covers wholly or not at all. The pictures are QuadPic's (GetCell)
MaskEdge:
  .ACCU 8
  .INDEX 8
  lda.w TMPA
  and #1
  sta.w TMPA
  txa
  and #2
  ora.w TMPA
  sta.w TMPA
  lda.w MASKPTR
  and #$40
  bne @bottom
  lda.w TMPA
  sta.l LMT
  bra @next
@bottom:
  lda.w TMPA
  asl a
  asl a
  ora.l LMT
  sta.l LMT
  rep #$30
  .ACCU 16
  .INDEX 16
  lda.l $7EF677                 ; the cells that the area got for it
  and #$00FF
  asl a
  asl a
  ora #$8000
  sta.l LMB
  lda.w MASKPTR                 ; / 128
  asl a
  xba
  and #$00FF
  bcc +
  ora #$0100
+ clc
  adc.w DPAGE+maskc
  and #$01FF
  pha
  and #$001F
  tax
  sep #$20
  .ACCU 8
  lda.l LMT
  cmp.l LMS,x
  beq @same
  sta.l LMS,x
  plx
  phx
  lda.w SLOTOF,x                ; another picture: its old place is free
  cmp #$FE
  bcs +
  rep #$20
  .ACCU 16
  and #$00FF
  asl a
  tay
  lda #$FFFF
  sta.w KEY,y
  sep #$20
  .ACCU 8
+ lda.l LMT
  beq +
  lda #1
+ eor #$FE                      ; $FE: no dot in it, no sprite; $FF: not there yet
  sta.w SLOTOF,x
@same:
  plx
@next:
  rep #$20
  .ACCU 16
  lda.w MASKPTR
  clc
  adc.w #64
  sta.w MASKPTR
  sep #$30
  .ACCU 8
  .INDEX 8
  rtl
MaskNext:                       ; the lines are written: this mask is new; the next lines
  rep #$20
  .ACCU 16
  lda.w MASKPTR
  pha
  clc
  adc.w #64
  sta.w MASKPTR
  pla
  asl a
  xba
  and.w #$003F
  tax
  sep #$20
  .ACCU 8
  lda.b #1
  sta.w MASKNEW,x
  sep #$10
  .INDEX 8
  rts

DarkMask:                       ; somebody whose first cell is $3A,$3B, size $3079: wholly in the dark? Then carry set and everything left as if every cell had been covered
  lda.w DARK
  beq @no
  lda.w WOPEN
  bne @no
  lda.w DPAGE+ring
  bne @no
  rep #$30
  .ACCU 16
  .INDEX 16
  lda.w $3079
  and.w #$000E
  tax
  lda.b $3A
  and.w #$00FF
  eor.w #$0080
  sec
  sbc.w #$0080
  clc
  adc.b $63
  sta.w DCX
  lda.b $3B
  and.w #$00FF
  eor.w #$0080
  sec
  sbc.w #$0080
  clc
  adc.b $65
  sta.w DCY
  sec
  sbc.w LIY
  clc
  adc.l @hl,x
  cmp.l @hr,x
  bcs @apart
  lda.w DCX
  sec
  sbc.w LIX
  clc
  adc.l @wl,x
  cmp.l @wr,x
  bcs @apart
@nol:
  sep #$30
  .ACCU 8
  .INDEX 8
@no:
  clc
  rtl
  .ACCU 16
  .INDEX 16
@apart:                         ; no cell of the light. Some tiles are never dark
  lda.w DARKT
  beq @all
  lda.l @h,x
  sta.w DSL
  lda.l @w,x
  sta.w DSC
  phx
@row:
  lda.w DCY
  cmp.w DPAGE+maph
  bcs @below
  asl a
  tax
  lda.w ROWLO,x
  sta.w DPAGE+mptr
  lda.w ROWBK,x
  sta.w DPAGE+mptr+2
  ldy.w DCX
  ldx.w DSC
  phd
  lda.w #DPAGE
  tcd
  sep #$20
  .ACCU 8
- cpy.b mapw
  bcs @out
  lda [mptr],y
@have:
  cmp.w DARKT
  bcc @light
  iny
  dex
  bne -
  rep #$20
  .ACCU 16
  pld
@next:
  inc.w DCY
  dec.w DSL
  bne @row
  plx
  bra @all
  .ACCU 8
@out:
  lda.w $2C5B
  bra @have
@light:
  rep #$20
  .ACCU 16
  pld
@lightx:
  plx
  bra @nol
@below:
  lda.w $2C5B
  and.w #$00FF
  cmp.w DARKT
  bcs @next
  bra @lightx
@all:                           ; its masks: all covered, most often they are already
  lda.l @n,x
  tay
  lda.l @st,x
  sta.w DSC
  lda.w MASKPTR
@mask:
  pha
  phx
  cmp.w #$2000
  bcs @filled
  asl a
  asl a
  asl a
  xba
  and.w #$00FF
  tax
  lda.l MASKST,x
  cmp.w #MCOVER
  bne @fill
  lda.l MASKST+2,x
  cmp.w #MCOVER
  beq @filled
@fill:
  lda 3,s
  sta.w MASKPTR
  lda.w #MCOVER
  sta.b $10
  sta.b $12
  phy
  sep #$30
  jsl MaskRow
  jsl MaskRow
  rep #$30
  ply
@filled:
  plx
  pla
  clc
  adc.w DSC
  dey
  bne @mask
  lda.w $365D
  clc
  adc.l @dp,x
  sta.w $365D
  sep #$20
  .ACCU 8
  lda.b $3A
  clc
  adc.l @da,x
  sta.b $3A
  lda.b $3B
  clc
  adc.l @db,x
  sta.b $3B
  lda.w $365C
  sec
  sbc.l @db,x
  sta.w $365C
  lda.b #$10
  trb.b $70
  sep #$30
  .INDEX 8
  sec
  rtl
; sizes in cells: 2x2, 2x4, 4x2, 4x4, 4x8 (81:7AC8 and behind)
@w:
  .dw 2, 2, 4, 4, 4
@h:
  .dw 2, 4, 2, 4, 8
@wl:
  .dw 1, 1, 3, 3, 3
@wr:
  .dw 13, 13, 15, 15, 15
@hl:
  .dw 1, 3, 1, 3, 7
@hr:
  .dw 13, 15, 13, 15, 19
@n:                             ; masks, and the way from one to the next
  .dw 1, 2, 2, 4, 8
@st:
  .dw 128, 256, 128, 128, 128
@da:
  .dw 0, 0, 2, 2, 2
@db:
  .dw 1, 3, 1, 3, 7
@dp:
  .dw $0000, $0080, $0040, $00C0, $01C0

; --- a new task: the original's address in $20,$21 -> A, Y = high and low byte of ours. X = task
FindTask:                       ; a new task's address in $20,$21 (the original's) -> A:Y = ours
  lda.b $21
  bpl +                         ; ours already?
  ldy.b $20
  rtl
+ lda 3,s                       ; the bank that asks: code of an area means its own events first (the same address can be both)
  and #7
  sta.w FTBANK
  phx
  rep #$30
  .ACCU 16
  .INDEX 16
  stz.w MASKPTR                 ; (only a place to remember it)
  lda.w FTBANK
  and.w #$0007
  cmp.w #6
  bne @program
  jsr @area
  lda.w MASKPTR
  bne @found
  jsr @prog
  bra @have
@program:
  jsr @prog
  lda.w MASKPTR
  bne @found
  jsr @area
@have:
  lda.w MASKPTR
  bne @found
  sep #$30
  .ACCU 8
  .INDEX 8
  jsl Trap
@found:
  .ACCU 16
  .INDEX 16
  sep #$30
  .ACCU 8
  .INDEX 8
  tay
  lda.w MASKPTR+1
  plx
  rtl
.ACCU 16
.INDEX 16
@prog:                          ; the program's own: address, bank, ours
  ldx.w #0
@next:
  lda.l TASKS,x
  beq @end
  cmp.b $20
  bne @no
  lda.l TASKS+4,x
  sta.w MASKPTR
@end:
  rts
@no:
  txa
  clc
  adc.w #6
  tax
  bra @next
@area:                          ; the area's events: address, ours; the table is in the bank of its code
  ldx.w AREAE
  phb
  lda.w AREABK
  sep #$20
  .ACCU 8
  pha
  plb
  rep #$20
  .ACCU 16
- lda.w $0000,x
  beq @out
  cmp.b $20
  beq @event
  inx
  inx
  inx
  inx
  bra -
@event:
  lda.w $0002,x
  sta.l $7E0000+MASKPTR
@out:
  plb
  rts
.ENDS
