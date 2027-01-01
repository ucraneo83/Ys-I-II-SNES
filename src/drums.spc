; The drums of the disc's pieces, played by the sound chip itself (docs/DRUMS.md): they lie in the chip's memory together with the drum sounds of a piece (tools/build_drums.py) and are only called while these are there. src/sound.spc
; has the way in: DRCODE = look for strokes that are due, + 3 = command $8F, + 6 = the piece begins. The variables are those of sound.spc.
.INCLUDE "drmem.inc"            ; SLOTAT, DRCODE, DRHEAD
.MEMORYMAP
SLOTSIZE $0140
DEFAULTSLOT 0
SLOT 0 DRCODE
.ENDME
.ROMBANKSIZE $0140
.ROMBANKS 1
.INCLUDE "drvars.inc"
.DEFINE DACT  $34              ; ACT, PAR and SVOL of sound.spc
.DEFINE PAR   $D5
.DEFINE SVOL  $CB
; at DRHEAD: number of sounds, the stream's level, address of the strokes (2), factor of the strokes' level, 0; per sound: address (2), pitch (2), 0. A stroke: blocks since the last one, sound + voice * 16 (255: none), volume; 254: go on at (2)
.BANK 0 SLOT 0
.ORG 0
.SECTION "drums" FORCE
  jmp !Due
  jmp !Cmd
Begin:                          ; command $90: does the piece that begins now have drums?
  mov DST, #0
  mov a, DNX
  beq +
  mov a, !DRHEAD+2
  mov DPT, a
  mov a, !DRHEAD+3
  mov DPT+1, a
  mov y, #0
  mov a, [DPT]+y
  mov DWT, a
  mov DWT+1, #0
  mov DERR, #0
  mov DST, #1
+ ret
Cmd:                            ; port 2: 1 = the next piece has them; 2 = not heard, but they count on; 3 = heard again
  cmp PAR, #2
  bne +
  mov a, DST
  beq @end
  mov DST, #2
@end:
  ret
+ mov x, #0                     ; the sounds' places into the directory, from sample 48 on
  mov y, #0
  mov a, !DRHEAD
  mov DT1, a
- mov a, !DRHEAD+6+y
  mov !$0AC0+x, a
  mov !$0AC2+x, a
  mov a, !DRHEAD+7+y
  mov !$0AC1+x, a
  mov !$0AC3+x, a
  mov a, y
  clrc
  adc a, #5
  mov y, a
  mov a, x
  clrc
  adc a, #4
  mov x, a
  dbnz DT1, -
  cmp PAR, #3
  bne +
  cmp DST, #2
  bne @end
  mov DST, #1
  ret
+ mov DNX, #1
  mov a, !DRHEAD+1
  mov SNOM, a
  ret
Due:
  mov a, DWT+1
  bmi @due
  bne @no
  mov a, DWT
  beq @due
@no:
  ret
@due:
  cmp DST, #1
  bne @on
  mov a, DWT+1
  beq +
  cmp a, #255
  bne @on
  cmp DWT, #246                 ; more than 10 blocks (14 ms) late: something else took the time (data for the chip): not heard
  bcc @on
+ mov y, #1
  mov a, [DPT]+y
  cmp a, #255
  beq @on
  mov DT1, a
  inc y
  mov a, [DPT]+y
  mov DT2, a
  call !Hit
@on:
  clrc
  adc DPT, #3
  adc DPT+1, #0
  mov y, #0
  mov a, [DPT]+y
  cmp a, #254
  bne +
  inc y
  mov a, [DPT]+y
  push a
  inc y
  mov a, [DPT]+y
  mov DPT+1, a
  pop a
  mov DPT, a
  mov y, #0
  mov a, [DPT]+y
+ mov y, #0
  addw ya, DWT
  movw DWT, ya
  bra Due
Hit:                            ; its voice, or any other, if an effect has that one
  mov a, DT1
  xcn a
  and a, #3
  mov x, a
  mov a, DACT+6+x
  beq @free
  mov x, #5
- mov a, DACT+6+x
  beq @free
  dec x
  bpl -
  ret
@free:
  mov DT3, x
  mov a, SVOL+1                 ; as loud as the stream is at the moment
  mov y, !DRHEAD+4             ; (3, or 4 for a quiet piece: at its full level the strokes are played as they are)
  mul ya
  cmp y, #0
  beq +
  mov a, #255
+ mov y, DT2
  mul ya
  mov DT2, y
  mov a, DT3
  xcn a
  mov $F2, a
  mov $F3, DT2
  inc $F2
  mov $F3, DT2
  inc $F2
  mov a, DT1
  and a, #15
  mov y, #5
  mul ya
  mov x, a
  mov a, !DRHEAD+8+x
  mov $F3, a
  inc $F2
  mov a, !DRHEAD+9+x
  mov $F3, a
  inc $F2
  mov a, DT1
  and a, #15
  clrc
  adc a, #48
  mov $F3, a
  inc $F2
  mov $F3, #0
  inc $F2
  inc $F2
  mov $F3, #127
  mov x, DT3
  mov a, !Mask+x
  mov $F2, #$4C
  mov $F3, a
  or a, DUSED
  mov DUSED, a
  ret
Mask:
  .db 1, 2, 4, 8, 16, 32
.ENDS
