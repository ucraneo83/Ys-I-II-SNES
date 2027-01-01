; Two more routines of the sound chip's program for Ys I with drums (docs/DRUMS.md): there was no room for them in its 2 KB, they lie in the unused half of the directory ($0B00) and come with the resident data.
; EXTRA = the stream's store has come round, + 3 = data for the memory while nothing is played
.MEMORYMAP
SLOTSIZE $0100
DEFAULTSLOT 0
SLOT 0 $0B00
.ENDME
.ROMBANKSIZE $0100
.ROMBANKS 1
.INCLUDE "drmem.inc"
.INCLUDE "drvars.inc"
.DEFINE PTR   $00               ; as in sound.spc
.DEFINE HEAD  $0C
.DEFINE LAST  $02
.DEFINE SFILL $C5
.BANK 0 SLOT 0
.ORG 0
.SECTION "extra" FORCE
  jmp !Round
  jmp !Fast
.IFDEF TWO                      ; Ys II: + 6 = the bell, + 9 = the six voices silent before other data come
  jmp !Bell
.DEFINE ACT   $34               ; as in sound.spc
.DEFINE COPY  $40
.DEFINE LEV   $64
.DEFINE FADE  $03
.DEFINE DUCK  $05
.DEFINE NMASK $07
.DEFINE TWOV  $DB
  mov x, #11
  mov a, #0
- mov ACT+x, a                  ; the effects end; the tracks of the music only stand still
  mov LEV+x, a
  mov COPY+x, a
  dec x
  cmp x, #5
  bne -
  mov y, #7
- mov $F2, y                    ; GAIN of the voices 0-5
  mov $F3, #0
  mov a, y
  clrc
  adc a, #$10
  mov y, a
  cmp a, #$67
  bne -
  mov a, TWOV
  bne +
  mov $F2, #$77                 ; and of the bell's
  mov $F3, #0
+ mov NMASK, #0
  mov $F2, #$3D
  mov $F3, #0
  mov FADE, #0
  mov DUCK, #0
  ret
Bell:                           ; command $8D: sample 46 once, on the eighth voice: the bell of area $46 (in its set only), 8000 values a second
  mov y, #0
  mov TWOV, #0
- mov a, !BellRegs+y
  mov $F2, a
  inc y
  mov a, !BellRegs+y
  mov $F3, a
  inc y
  cmp y, #10
  bne -
  mov a, !$0ABC-5               ; (its level lies in the free entry before it)
  mov $F2, #$70
  mov $F3, a
  mov $F2, #$71
  mov $F3, a
  mov $F2, #$4C
  mov $F3, #$80
  ret
BellRegs:
  .db $72, $00, $73, $04, $74, 46, $75, 0, $77, 127
.ENDIF
Round:                          ; YA = what is in store now, exactly - if we noticed at once; we may have been busy for up to 8 ms, and always in the same direction. The stream does not mind, but a stroke would come too late by that.
  movw DT1, ya                  ; So the strokes go by the two clocks: the voice (pitch 1489) plays 0.9996948 blocks while the timer (8000 / 11) counts one, that is 0.54 blocks less in a round of 1768
  subw ya, SFILL
  movw DT3, ya                  ; (DT1 and DT3 are used as words here)
  clrc
  adc a, #8
  cmp a, #17
  bcc @small
  movw ya, DT3                  ; more than eight blocks off: counts were lost
  addw ya, DWT
  movw DWT, ya
@small:
.IFDEF TWO                      ; Ys II: every piece has its own rate and store; the blocks (of 256) come with its set
  mov a, DERR
  clrc
  adc a, !DRHEAD-2
  mov DERR, a
  bcc +
  incw DWT
+ mov a, !DRHEAD-1               ; whole blocks besides: 0, 1 (divider 17: the pitch is 963, not 963.76) or 255 = one less
  beq +
  bmi @less
  incw DWT
  bra +
@less:
  decw DWT
+ movw ya, DT1
.ELSE
  clrc
  adc DERR, #138
  bcc +
  incw DWT
+ movw ya, DT1
.ENDIF
  movw SFILL, ya
  ret
Fast:                           ; HEAD threes to PTR; each is answered as soon as it was read, so that the main processor gets the next one while this one is stored
  mov y, #0
@wait:
  mov a, $F4
  cmp a, LAST
  beq @wait
  mov LAST, a
  mov DT1, $F5
  mov DT2, $F6
  mov DT3, $F7
  mov $F4, a
  mov a, DT1
  mov [PTR]+y, a
  inc y
  mov a, DT2
  mov [PTR]+y, a
  inc y
  mov a, DT3
  mov [PTR]+y, a
  inc y
  cmp y, #255
  bne +
  mov y, #0
  clrc
  adc PTR, #255
  adc PTR+1, #0
+ decw HEAD
  bne @wait
  ret
.ENDS
