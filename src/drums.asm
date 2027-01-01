; The main processor's part of the drums (docs/DRUMS.md): which parts of the sound chip's memory have to be sent before a piece begins. The blocks are made by tools/build_drums.py and lie in the gaps of the cartridge
; (tools/mkrom.py puts them there and writes the table SNDSETS). They go as Ys II's sounds do: SoundNew announces one, SoundMore sends it when there is time.
.IF BOOK == 1
.DEFINE SNDREQ  $021E           ; the block that shall go, + 1
.DEFINE DRSET   $021F           ; the set the chip has, + 1; 0 none
.DEFINE SNDSAVE $022C
.ELSE
.DEFINE DRSET   $022F           ; (Ys II: SNDREQ, SNDCUR and SNDSAVE stand in sound.asm. SNDCUR = the area's set)
.ENDIF
; Their counters lie below our direct page: the cutscenes use all of bank $7F for their pictures and wrote over them there (no sound in the opening, a crash in the ending of Ys II; test/run_films.sh)
.DEFINE SLOTCUR $7E1F00         ; the chip's own piece that lies in the slot (0 = none, or drums)
.DEFINE DRBAD   $7E1F01         ; of the set: 2 = its back was spoiled by the books of speech
.DEFINE DRDAM   $7E1F06         ; so many blocks of its front were spoiled by pieces of the chip's own (a jingle only takes the first)
.DEFINE DRNXT   $7E1F02         ; blocks to send: the next one ...
.DEFINE DRCNT   $7E1F03         ; ... and how many
.DEFINE DRARM   $7E1F04         ; 1 = the chip knows that the next piece has drums
.DEFINE DRBACK  $7E1F05         ; the front is on its way back while the piece goes on: then the drums are heard again
.INCLUDE "drums.inc"            ; SNDSETS, OWNOF, DRUMOF, DRFROM (first block of each set, then the end), DRFIRST

DrumClear:                      ; at the start; 8-bit A
  lda #0
  sta.w SNDREQ
  sta.w DRSET
  sta.l SLOTCUR
  sta.l DRBAD
  sta.l DRDAM
  sta.l DRCNT
  sta.l DRARM
  sta.l DRBACK
  rts

DrumSlot:                       ; vertical blank, the chip has answered, 8-bit A, 16-bit X, data bank $80: is the next sound a piece of the chip's own that is not there yet? carry: its track is announced
.IF BOOK == 2
  lda.l DRCNT                   ; (also with an MSU-1, when nobody asks for DrumNext)
  beq +
  jmp DrumNext@more
+
.ENDIF
  lda.w SNDR
  cmp.w SNDN
  beq @no
  inc a
  and #7
  jsr DrumIndex
  lda.w SNDQ,x
  beq @no
  cmp #$12
  bcs @no
  cmp.l SLOTCUR
  beq @no
  sta.l SLOTCUR
  ldx #0
- cmp.l OWNOF,x
  beq @found
  inx
  cpx #DRFIRST
  bne -
@no:
  clc
  rts
@found:
  lda.l OWNDAM,x
  cmp.l DRDAM
  bcc +
  sta.l DRDAM
+ txa
.IF BOOK == 2                   ; two blocks: the places of its waves, then itself
  asl a
  adc #OWNBASE+1
  sta.l DRNXT
  lda #1
  sta.l DRCNT
  lda.l DRNXT
.ELSE
  inc a
.ENDIF
  sta.w SNDREQ
  jsl SoundNew
  sec
  rts

DrumIndex:                      ; A -> X
  rep #$20
  .ACCU 16
  and #$00FF
  tax
  sep #$20
  .ACCU 8
  rts

.IF BOOK == 2
DrumArea:                       ; vertical blank, the chip has answered, 8-bit A, 16-bit X, data bank $80: another area's sounds go to the chip (SNDREQ), in two blocks: between them lie the places of the drums or of the chip's own piece
  lda.w SNDR                    ; the chip's own piece shall end ($81): that goes first, or it would be heard once more after the area's sounds
  cmp.w SNDN
  beq @area
  inc a
  and #7
  jsr DrumIndex
  lda.w SNDQ,x
  cmp #$81
  bne @area
  sta $2141
  txa
  sta.w SNDR
  lda.w SNDC
  inc a
  sta.w SNDC
  sta $2140
  rtl
@area:
  lda.w SNDREQ                  ; the area's second block follows
  sta.l DRNXT
  lda #1
  sta.l DRCNT
  lda.w SNDREQ
  dec a
  cmp #BELLSET
  bne +
  lda #2                        ; the belfry: and the bell, which lies in the drums' place
  sta.l DRCNT
  lda #0
  sta.w DRSET
  sta.l DRARM
+ lda.w STRNEW
  bne @new
  lda.l DRARM
  beq @go
  lda.l $7E319A
  beq @go
  cmp #$30
  bcs @go
  lda #1                        ; the same piece goes on: its drums are heard again as soon as all is there
  sta.l DRBACK
  bra @go
@new:
  lda #0
  sta.l DRARM
@go:
  jmp SoundNew
.ENDIF

DrumOf:                         ; -> A = the set of the disc's piece MSUTRK, + 1 (0: it has none), X = that - 1
  ldx #0
- lda.l DRUMOF,x
  beq @none
  cmp.w MSUTRK
  beq @this
  inx
  bra -
@this:
  txa
  inc a
@none:
  rts

DrumNext:                       ; vertical blank, the chip has answered, 8-bit A, 16-bit X, data bank $80 -> carry: something went to the chip in this picture
  lda.l DRCNT
  beq @slot
@more:
  dec a
  sta.l DRCNT
  lda.l DRNXT
  inc a
  sta.l DRNXT
  sta.w SNDREQ                  ; (block + 1)
  jsl SoundNew
  sec
  rts
@slot:
  lda.l DRBACK
  beq +
  lda #0
  sta.l DRBACK
  lda #3
  bra @say
+ jsr DrumSlot
  bcs @yes
  lda.w STRNEW
  bne +
  jmp @goes
+ jsr DrumOf
  bne @drums
  lda.l DRARM                   ; the piece that begins has none
  beq @no
  lda #0
  sta.l DRARM
@say:                           ; command $8F
  sta $2142
  lda #$8F
  sta $2141
  lda.w SNDC
  inc a
  sta.w SNDC
  sta $2140
@yes:
  sec
  rts
@no:
  clc
  rts
@drums:
  cmp.w DRSET
  beq @have
  sta.w DRSET                   ; another set: all of it
  lda.l DRFROM+1,x
  sec
  sbc.l DRFROM,x
  sta.l DRCNT
  lda #0
  sta.l DRBAD
  lda #$91                      ; the old piece is silent at once: it would play on without its drums until the new set is there (a second). Over, not only paused: then the chip takes the set twice as fast
  sta.w STRCMD
  bra @first
@have:
  lda.l DRDAM
  bne @front
  lda.l DRBAD
  beq @arm
  bra @back
@front:
  lda.l DRDAM
  sta.l DRCNT
@first:
  lda.l DRFROM,x
  sta.l DRNXT
  lda #0
  sta.l SLOTCUR
  sta.l DRDAM
  bra @unarmed
@back:
  lda #0
  sta.l DRBAD
  lda #1
  sta.l DRCNT
  lda.l DRFROM+1,x
  dec a
  sta.l DRNXT
@unarmed:
  lda.w STRNEW                  ; (the piece goes on while its front comes back: the chip knows all about it)
  beq +
  lda #0
  sta.l DRARM
+ lda.w STRCMD                  ; (that it is silent goes first)
  cmp #$91
  beq @yes
  jmp DrumNext
@arm:
  lda.l DRARM
  bne @no
  inc a
  sta.l DRARM
  jmp @say
@goes:                          ; a piece goes on after one of the chip's own: its drums back
  lda.l DRDAM
  beq @nope
  lda.l DRARM
  beq @nope
  lda.l $7E319A
  beq @nope
  cmp #$30
  bcs @nope
  jsr DrumOf
  beq @nope
  cmp.w DRSET
  bne @nope
  lda #1
  sta.l DRBACK
  jmp @front
@nope:
  clc
  rts
