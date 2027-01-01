; Music and speech of the CD on the sound chip (tools/build_stream.py): a voice that is fed all the time. In a vertical blank with nothing else to say, StreamTick announces
; a chunk of 153 bytes and sets up HDMA 1-3: in the first 51 lines of the picture they bring three bytes per line to the sound chip, which reads along. It has about three
; seconds in store and tells how much (port 2) and how many chunks arrived whole (port 1). With an MSU-1 only the pieces it has no file for.
.DEFINE STRNEW  $1B5A           ; a piece that shall begin (its number is in MSUTRK)
.DEFINE STRCTL  $1B5B           ; 1 = once, 3 = again and again
.DEFINE STRCMD  $1B5C           ; what else the sound chip shall do: $92 fade (STRPAR = how fast), $93 full volume, $94 stop where it is, $95 go on
.DEFINE STRPAR  $1B5D
.DEFINE STRACT  $1B5E           ; there is something to send
.DEFINE STROK   $1B5F           ; chunks that had arrived last time
.DEFINE STRADR  $1B60           ; the next chunk
.DEFINE STRBK   $1B62           ; its bank as a number in STRBANK
.DEFINE STRCNT  $1B64           ; chunks left of this pass
.DEFINE STRROW  $1B66           ; the piece's line in STRTAB
.DEFINE STRT1   $1B68           ; the three HDMA tables: lines, address, 0
.DEFINE STRT2   $1B6C
.DEFINE STRT3   $1B70
.DEFINE STROFF  $1B75           ; the music's part of the cartridge cannot be reached
.DEFINE STRWAIT $1B76           ; pictures without an answer from the sound chip
.DEFINE STRSYNC $1B77           ; how often the two had to find each other again (never, the tests want)
.DEFINE STRNUM  $1B78           ; a sound went along with the chunk: SNDR as it was before, + $80
.DEFINE STRLOST $1B74           ; chunks that did not arrive (sent again)
.BASE $A0
.BANK 5 SLOT 0
.SECTION "stream" SEMIFREE
.ACCU 8
.INDEX 16
.INCLUDE "stream.inc"           ; STRTAB: number, divider, bank, address, chunks; the same for the loop (chunks 0: none); STRBANK
StrCount:                       ; what port 0 gets line by line
.REPEAT 308 INDEX I
  .db I & 255
.ENDR

StreamTick:                     ; vertical blank, 8-bit A, 16-bit X and Y, data bank $80
  lda.w MSUON
  beq +
  lda.w CARTNOW
  beq @not
+ lda.w STROFF
  beq +
@not:
  rtl
+ ldx.w SNDLEFT
  beq +
  rtl
+ lda.w SNDC
  cmp $2140
  beq +
  inc.w STRWAIT                 ; a third of a second without an answer: its last number counts again, or both would wait for ever
  lda.w STRWAIT
  cmp #20
  bcs @again
  rtl
@again:
  stz.w STRWAIT
  inc.w STRSYNC
  lda $2140
  sta.w SNDC
  rtl
+ stz.w STRWAIT
  lda.w STRACT
  beq @news
  cmp #2                        ; a chunk was sent last time: did it arrive?
  bne @news
  dec.w STRACT
  lda $2141
  cmp.w STROK
  bne +
  inc.w STRLOST
  lda.w STRNUM                  ; then the sound that went with it did not arrive either
  beq @news
  and #7
  sta.w SNDR
  bra @news
+ sta.w STROK
  jsr StrNext
@news:
.IFDEF DRUMS
  lda.w STRCMD                  ; the old piece shall stop: before anything is sent for the next one
  cmp #$94
  beq @stop
  cmp #$91
  bne +
@stop:
  jmp @cmd
+
.ENDIF
.IF BOOK == 2
  lda.w SNDREQ                  ; other sounds first, but only when the new area has said what music it wants (SONGW), and the old one was told to stop
  beq +
.IFDEF DRUMS
  lda.l SONGW
  bne @later
  lda.w STRCMD
  beq @area
  jmp @cmd
@area:
  jmp DrumArea
.ELSE
  lda.l SONGW
  bne +
  lda.w STRCMD
  bne @cmd
  jmp SoundNew
.ENDIF
+
.ENDIF
.IFDEF DRUMS
  jsr DrumNext                  ; what a piece needs before it begins
  bcc +
  rtl
+
.ENDIF
@later:
  lda.w STRNEW
  beq +
  jmp StrBegin
+ lda.w STRCMD
  beq @feed
@cmd:
  sta $2141
  lda.w STRPAR
  sta $2142
  stz.w STRCMD
  lda.w CARTNOW
  cmp #2
  bne StrSend
  stz.w CARTNOW
  bra StrSend
@feed:
  lda.w STRACT
  beq @idle
  lda $2142
  cmp #105                      ; it has enough: 1695 of 1768 blocks at most, and two chunks of 30 may be on their way
  bcs @idle
  jmp StrChunk
@idle:                          ; nothing this time (the sound chip waits for this before it does its own work); a sound that waits is as good (SoundSend)
  lda.w SNDR
  cmp.w SNDN
  bne @end
  lda #$9E
  sta $2141
  bra StrSend
@end:
  rtl
StrSend:
  lda.w SNDC
  inc a
  sta.w SNDC
  sta $2140
  rtl

StrChunk:
  lda $2137                     ; only while there is time: HDMA has to be ready before the first line of the picture (lines 225-255; read twice: the next reader gets the low byte again)
  lda $213F
  lda $213D
  xba
  lda $213D
  xba
  cmp #$E1
  bcs +
  rtl
+
  lda #$B3                      ; 51 lines, new data in each
  sta.w STRT1
  sta.w STRT2
  sta.w STRT3
  stz.w STRT1+3
  stz.w STRT2+3
  stz.w STRT3+3
  rep #$20
  .ACCU 16
  lda.w STRADR
  sta.w STRT1+1
  clc
  adc #102
  sta.w STRT2+1
  lda.w SNDC
  and #$00FF
  clc
  adc #StrCount+2
  sta.w STRT3+1
  sep #$20
  .ACCU 8
  lda #$41                      ; HDMA 1: ports 1 and 2
  sta $4310
  sta $4311
  ldx #STRT1
  stx $4312
  stz $4314
  lda #$40                      ; HDMA 2: port 3
  sta $4320
  lda #$43
  sta $4321
  ldx #STRT2
  stx $4322
  stz $4324
  lda #$40                      ; HDMA 3: port 0, last
  sta $4330
  sta $4331
  ldx #STRT3
  stx $4332
  stz $4334
  lda #:StrCount
  sta $4337
  ldx.w STRBK
  lda.l STRBANK,x
  sta $4317
  sta $4327
  stz.w STRNUM                  ; a sound goes along on port 2: if it took a picture for itself, texts (a sound every four pictures) would eat up the store
  lda.w SNDR
  cmp.w SNDN
  bne +
  stz $2142
  bra ++
+ ora #$80
  sta.w STRNUM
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
.IFDEF DRUMS
  beq +                         ; a piece of the chip's own whose track is not there yet: it waits for DrumSlot
  cmp #$12
  bcs +
  cmp.l SLOTCUR
  beq +
  lda.w STRNUM
  and #7
  sta.w SNDR
  stz.w STRNUM
  lda #0
+
.ENDIF
  sta $2142
++ lda #$9F
  sta $2141
  lda.w SNDC
  inc a
  sta $2140
  clc
  adc #51
  sta.w SNDC
  lda.w HDMAB
  ora #$0E
  sta $420C
  lda #2
  sta.w STRACT
  rtl

StrNext:                        ; on to the next chunk
  ldx.w STRCNT
  dex
  stx.w STRCNT
  beq @over
  rep #$20
  .ACCU 16
  lda.w STRADR
  clc
  adc #153
  cmp #$8000+214*153
  bcc +
  inc.w STRBK
  lda #$8000
+ sta.w STRADR
  sep #$20
  .ACCU 8
  rts
@over:
  ldx.w STRROW
  lda.w STRCTL
  cmp #3
  bne @last
  rep #$20
  .ACCU 16
  lda.l STRTAB+13,x
  beq @last
  sta.w STRCNT
  lda.l STRTAB+11,x
  sta.w STRADR
  lda.l STRTAB+9,x
  sta.w STRBK
  sep #$20
  .ACCU 8
  rts
@last:
  sep #$20
  .ACCU 8
  stz.w STRACT
  rts

StrBegin:
  stz.w STRNEW
  lda.w STRCMD
  cmp #$94                      ; (the old piece shall stop: it does)
  bne +
  stz.w STRCMD
+
  stz.w STRACT
  stz.w STROK
  ldx #0
- lda.l STRTAB,x
  beq @none
  cmp.w MSUTRK
  beq @found
  rep #$20
  .ACCU 16
  txa
  clc
  adc #15
  tax
  sep #$20
  .ACCU 8
  bra -
@none:                          ; not on the cartridge: silence
  lda.w MSUTRK
  sta.w MSUBAD
  lda #$91
  sta $2141
  jmp StrSend
@found:
  stx.w STRROW
.IF BOOK == 1
.IFDEF DRUMS
  lda.l STRTAB+1,x              ; packed: its books come where the back of the drums lies
  bmi +
  lda #2
  sta.l DRBAD
+
.ENDIF
.ENDIF
  rep #$20
  .ACCU 16
  lda.l STRTAB+3,x
  sta.w STRBK
  lda.l STRTAB+5,x
  sta.w STRADR
  lda.l STRTAB+7,x
  sta.w STRCNT
  sep #$20
  .ACCU 8
  inc.w STRACT
  lda.l STRTAB+1,x
  sta $2142
  lda #$90
  sta $2141
  jmp StrSend
.ENDS
