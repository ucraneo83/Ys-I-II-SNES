; Sounds, the main processor's part. At the start the sound chip gets its program (SoundLoad), then its data piece by piece while the main processor waits for the
; next picture (SoundMore); after that only numbers (SoundSend, in every vertical blank).
.DEFINE SNDIMG  $E08000         ; made by port/build_snd.sh: size, address, bytes of the program; 0 and the address to start at; then the data: how many threes, 0, the threes
.DEFINE SNDR    $1B40           ; the last number that went to the sound chip (place in SNDQ)
.DEFINE SNDC    $1B41           ; counter of what went there
.DEFINE SNDLEN  $1B42           ; size of a block
.DEFINE SNDBK   $1B44           ; bank of the image
.DEFINE SNDP    $1B46           ; where the data go on
.DEFINE SNDLEFT $1B48           ; how many threes are left
.DEFINE MSUON   $1B52           ; 1 = there is an MSU-1 (music and speech of the disc, files from tools/build_msu.py)
.DEFINE MSUTRK  $1B53           ; the track that was chosen last
.DEFINE MSUCTL  $1B54           ; what goes to its control register as soon as the file is there (1 play, 3 play again and again)
.DEFINE CARTNOW $1B7B           ; there is an MSU-1, but not a file for this piece: 1 = it comes from the cartridge, 2 = that has to stop, the next one has a file
.DEFINE MSUBAD  $1B55           ; the last track that has no file
.DEFINE MSUVOL  $1B56           ; volume * 256
.DEFINE MSUFADE $1B58           ; how much it falls per picture
.DEFINE MSUFULL 224             ; full volume; fits VOL in port/snd_conv.py (one voice of the chip : the disc as on the console)
.IF BOOK == 2
.DEFINE SNDREQ  $021E           ; another area: its set of sounds, + 1 (sndarea.inc, made by the build)
.DEFINE SNDCUR  $021F           ; the set that the chip has
.DEFINE SNDSAVE $022C
.ENDIF
.BASE $A0
.BANK 5 SLOT 0
.SECTION "sound" SEMIFREE
.ACCU 8
.INDEX 16
SndByte:                        ; -> A = the next byte of the image: X = address; the data bank is $80 again
  lda.w SNDBK
  pha
  plb
  lda.w $0000,x
  xba
  lda #$80
  pha
  plb
  xba
  inx
  bne +
  ldx #$8000
  inc.w SNDBK
+ rts

SoundLoad:                      ; from Start: 8-bit A, 16-bit X and Y, data bank $80
  stz.w MSUON
  ldx $2002
  cpx #$2D53                    ; S-MSU1
  bne +
  ldx $2004
  cpx #$534D
  bne +
  ldx $2006
  cpx #$3155
  bne +
  stz $2007
  inc.w MSUON
+ ldx #62                       ; is the second half of the cartridge there (bank $01), or only the first once more (bank $81)? Not everything knows this kind of cartridge: then no music instead of noise
- rep #$20
  .ACCU 16
  lda.l $018000,x
  cmp.l $818000,x
  sep #$20
  .ACCU 8
  bne +
  dex
  dex
  bpl -
  inc.w STROFF
+
  rep #$20
  .ACCU 16
  lda #$BBAA                    ; the chip's own loader is ready
- cmp $2140
  bne -
  sep #$20
  .ACCU 8
  lda #SNDIMG>>16
  sta.w SNDBK
  ldx #SNDIMG&$FFFF
  lda #$CC
  pha                           ; what begins the next block
@block:
  jsr SndByte
  sta.w SNDLEN
  jsr SndByte
  sta.w SNDLEN+1
  jsr SndByte
  sta $2142
  jsr SndByte
  sta $2143
  lda.w SNDLEN
  ora.w SNDLEN+1
  sta $2141                     ; 0 = start
  pla
  sta $2140
- cmp $2140
  bne -
  sta.w SNDC
  ldy.w SNDLEN
  beq @done
  ldy #0
@next:
  jsr SndByte
  sta $2141
  tya
  sta $2140
- cmp $2140
  bne -
  iny
  cpy.w SNDLEN
  bne @next
  clc
  adc #3
  bne +
  inc a
+ pha
  bra @block
@done:
.IFDEF DRUMS
  jsr DrumClear
.ENDIF
  stz.w SNDR
  stx.w SNDP
  jsr SndByte                   ; the first three bytes are the number of the others
  sta.w SNDLEFT
  jsr SndByte
  sta.w SNDLEFT+1
  ldx.w SNDLEFT
  inx
  stx.w SNDLEFT
  rtl

.IF BOOK == 2
.INCLUDE "sndarea.inc"          ; (with drums SNDSETS stands in drums.inc) SNDAREA: per file of an area (from $34 on, every other one) the number of its set; SNDSETS: address, bank of each
SoundArea:                      ; from LoadArea: 8 bits, data bank $7E: does this area need other sounds?
  phx
  php
  sep #$30
  .ACCU 8
  .INDEX 8
  lda.w $2E49
  sec
  sbc #$34
  lsr a
  cmp #15
  bcs +
  tax
  lda.l SNDAREA,x
  cmp.w SNDCUR
  beq +
  sta.w SNDCUR
  inc a
  sta.w SNDREQ
.IFNDEF DRUMS                   ; (with them the chip's own pieces have their own waves and go on)
  lda.w $319A                   ; the sound chip's own music ends with that: also the same one has to begin again
  cmp #$30
  bcc +
  stz.w $319A
.ENDIF
+ plp
  plx
  rtl
  .INDEX 16
.DEFINE SETS 1
.ENDIF
.IFDEF DRUMS
.INCLUDE "drums.asm"
.IF BOOK == 1
.DEFINE SETS 1
.ENDIF
.ENDIF
.IFDEF SETS
SoundNew:                       ; vertical blank, the chip has answered: 8-bit A, 16-bit X, data bank $80
  lda.w SNDREQ
  dec a
  stz.w SNDREQ
  rep #$20
  .ACCU 16
  and #$00FF
  asl a
  asl a
  tax
  lda.l SNDSETS,x
  sta.w SNDP
  lda.l SNDSETS+2,x
  sta.w SNDBK
  sta.w SNDSAVE                 ; (SndByte may step into the next bank)
  sep #$20
  .ACCU 8
  ldx.w SNDP
  jsr SndByte                   ; how many threes; they themselves go along first
  sta.w SNDLEFT
  jsr SndByte
  sta.w SNDLEFT+1
  rep #$20
  .ACCU 16
  lda.w SNDSAVE
  sta.w SNDBK
  inc.w SNDLEFT
  sep #$20
  .ACCU 8
.IFDEF DRUMS
  lda #$8E
.ELSE
  lda #$8C
.ENDIF
  sta $2141
  lda.w SNDC
  inc a
  sta.w SNDC
  sta $2140
  rtl
.ENDIF
SoundMore:                      ; 8-bit A, 16-bit X and Y, data bank $80, while there is nothing else to do: 48 bytes
  ldy.w SNDLEFT
  beq @end
.IFDEF DRUMS
  jmp SoundFast
.ENDIF
  ldx.w SNDP
  lda #16
  sta.w SNDLEN
@three:
  lda.w SNDC
- cmp $2140                     ; the last ones were taken
  bne -
  jsr SndByte
  sta $2141
  jsr SndByte
  sta $2142
  jsr SndByte
  sta $2143
  lda.w SNDC
  inc a
  sta.w SNDC
  sta $2140
  dey
  beq +
  dec.w SNDLEN
  bne @three
+ stx.w SNDP
  sty.w SNDLEFT
@end:
  rtl

MsuTick:                        ; vertical blank, 8-bit A, 16-bit X, data bank $80
  lda.w MSUON
  beq @end
  lda.w MSUCTL
  beq @fade
  bit $2000
  bvs @end                      ; still looking for the file
  lda $2000
  and #8
  beq +
  lda.w MSUTRK                  ; there is none: then from the cartridge
  sta.w MSUBAD
  stz.w MSUCTL
  stz.w STRCMD
  lda #1
  sta.w STRNEW
  sta.w CARTNOW
  rtl
+ lda.w MSUVOL+1
  sta $2006
  lda.w MSUCTL
  sta $2007
  stz.w MSUCTL
@fade:
  rep #$20
  .ACCU 16
  lda.w MSUVOL
  sec
  sbc.w MSUFADE
  bcs +
  lda #0
+ sta.w MSUVOL
  sep #$20
  .ACCU 8
  xba
  sta $2006
@end:
  rtl

.IFDEF DRUMS
SoundFast:                      ; the same, 96 bytes, for blocks that lie within one bank; the next three bytes are fetched before the sound chip has answered (src/extra.spc). Y = threes left, not 0
  ldx.w SNDP
  lda.w SNDC
  pha                           ; 1,s = counter
  lda #32
  pha                           ; 1,s = threes in this go, 2,s = counter
  phd
  pea $2100
  pld
  phb
  lda.w SNDBK
  pha
  plb
@three:
  rep #$20
  .ACCU 16
  lda.w $0000,x
  pha
  sep #$20
  .ACCU 8
  lda.w $0002,x
  xba
  lda 7,s                       ; (under the word, the bank and D)
- cmp $40
  bne -
  pla
  sta $41
  pla
  sta $42
  xba
  sta $43
  lda 5,s
  inc a
  sta 5,s
  sta $40
  inx
  inx
  inx
  dey
  beq +
  lda 4,s
  dec a
  sta 4,s
  bne @three
+ plb
  pld
  pla
  pla
  sta.w SNDC
  stx.w SNDP
  sty.w SNDLEFT
  rtl
.ENDIF

SoundSend:                      ; vertical blank, 8-bit A, 16-bit X, data bank $80: one number per picture, as soon as the last one was taken
  ldx.w SNDLEFT
  bne @end
  lda.w SNDC
  cmp $2140
  bne @end
.IF BOOK == 2
  lda.w SNDREQ
  beq +
  lda.l SONGW                   ; (not before the new area has said what music it wants)
  bne @end
.IFDEF DRUMS
  jmp DrumArea
.ELSE
  jmp SoundNew
.ENDIF
+
.ENDIF
.IFDEF DRUMS
  jsr DrumSlot
  bcs @end
.ENDIF
  lda.w SNDR
  cmp.w SNDN
  beq @end
  inc a
  and #7
  sta.w SNDR
  rep #$20
  .ACCU 16
  and #$0007
  tax
  sep #$20
  .ACCU 8
  lda.w SNDQ,x
  sta $2141
  lda.w SNDC
  inc a
  sta.w SNDC
  sta $2140
@end:
  rtl

SoundOff:                       ; before a start from inside the game, any registers, no HDMA: the sound chip goes back to its own loader
  sei
  rep #$10
  .INDEX 16
  sep #$20
  .ACCU 8
  lda #0
  sta.l $002007                 ; the disc's music stops
@again:                         ; (it may not have listened the first time: then once more)
  lda.l $002140
  inc a
  cmp #$CC                      ; this number would tell its loader to begin at once, with whatever the other ports hold: first a command that does nothing
  bne +
  lda #$8C
  sta.l $002141
  lda #$CC
  bra @send
+ pha
  lda #$FF
  sta.l $002141
  pla
@send:
  sta.l $002140
  ldx #$1000
- dex
  bne -
  lda.l $002140
  cmp #$AA
  bne @again
  lda.l $002141
  cmp #$BB
  bne @again
  rtl
.ENDS
