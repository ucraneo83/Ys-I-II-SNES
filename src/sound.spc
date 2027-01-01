; The program of the SNES's sound chip, for both games. It plays the tracks made by port/snd_conv.py: 12 tracks, 0-5 = the original's six channels for music, 6-11 = the same
; channels for effects; an effect owns its channel (voice) as long as its track runs, the music goes on silently below it, as in the original's driver.
; Ys II has other sounds in every area and changes them on the way (NewData); its belfry has a bell (Bell).
; Port 0 = counter of the main processor's commands (answered with the same number), port 1 = command: a number of a sound, or $80 and up (see Command).
.MEMORYMAP
SLOTSIZE $0800
DEFAULTSLOT 0
SLOT 0 $0200
.ENDME
.ROMBANKSIZE $0800
.ROMBANKS 1

.DEFINE HEADS $0C00            ; per number: address of its header
.DEFINE PTR   $00
.DEFINE LAST  $02              ; the last command
.DEFINE FADE  $03              ; steps for one level when music fades: added up in FACC
.DEFINE FACC  $04
.DEFINE DUCK  $05              ; levels taken off the music
.DEFINE PAUSE $06              ; bit 0 music, bit 1 effects
.DEFINE NMASK $07              ; voices with noise
.DEFINE NRATE $08
.DEFINE BIT   $09
.DEFINE VOICE $0A
.DEFINE TMP   $0B
.DEFINE HEAD  $0C
.DEFINE PL    $10              ; per track: where it reads
.DEFINE PH    $1C
.DEFINE WAIT  $28
.DEFINE ACT   $34
.DEFINE COPY  $40              ; bytes left of a repeated part, and where to go on then
.DEFINE RL    $4C
.DEFINE RH    $58
.DEFINE LEV   $64
.DEFINE PITL  $70
.DEFINE PITH  $7C
.DEFINE SMP   $88
.DEFINE VL    $94
.DEFINE VR    $A0
.DEFINE NOI   $AC              ; 0 or rate + $80
.DEFINE DIRTY $B8
; the streamed voice (6): music and speech of the CD, fed by the main processor (src/stream.asm)
.DEFINE RING  $C000            ; its store: 59 chunks of 30 blocks of 9 bytes
; A chunk comes packed (tools/vqstream.c): 30 blocks of 5 bytes, the byte of range and filter and 4 numbers of groups of 4 steps. The groups are in the books, which a piece brings along in its first 14 chunks
.DEFINE BOOK  $B700            ; four books, each: the 256 groups' first bytes, then their second ones. Bits 0 and 1 of a block's first byte say which one it uses
.DEFINE RX    $BF00            ; the chunk that comes in
.DEFINE UBK   $DD
.DEFINE BKP   $D6              ; where the next part of the book goes
.DEFINE SBK   $D8              ; parts of it still to come
.DEFINE UBL   $D9
.DEFINE UX    $DA
.DEFINE TWOV  $DB              ; 1 = the eighth voice plays the same as the streamed one, half as loud again: the packed sound shoots over its peaks and has to stay lower (tools/build_stream.py). 0 while the bell has that voice
.DEFINE WHOLE $DC              ; 1 = this piece comes in whole blocks of 9 bytes, 17 to a chunk, without a book (bit 7 of the divider): its store is 104 chunks
.DEFINE SON   $C4              ; 0 silent, 1 filling, 2 playing
.DEFINE SFILL $C5              ; blocks in store (2 bytes)
.DEFINE SWP   $C7              ; where the next chunk goes, and its number
.DEFINE SWB   $C9
.DEFINE SOK   $CA              ; chunks that arrived since the beginning
.DEFINE SVOL  $CB              ; volume * 256
.DEFINE SFAD  $CD              ; what it loses per step
.DEFINE SDIV  $CE              ; 128000 / SDIV values a second, 8000 / SDIV blocks
.DEFINE STM   $D0
.DEFINE SPAU  $D1
.DEFINE SNEW  $CF              ; steps since the voice began, down to 0: until then the mark of its end is an old one
.DEFINE PEND  $D2              ; steps to do
.DEFINE EXP   $D4              ; the main processor's count: its next command has the number after this
.DEFINE PAR   $D5              ; port 2 with a command
.DEFINE SYNC  $D3              ; the main processor has said what it had to say in this picture
.IFDEF DRUMS                   ; Ys I: the chip's own pieces lie in one place, one at a time, and the disc's drums are played by src/drums.spc
.INCLUDE "drmem.inc"
.INCLUDE "drvars.inc"
.ENDIF

.BANK 0 SLOT 0
.ORG 0
.SECTION "driver" FORCE
Start:
  mov x, #$CF
  mov sp, x
  mov a, #0
  mov x, #0
- mov (x)+, a
  cmp x, #$F0
  bne -
  mov y, #0                     ; all voices: silent, no envelope of its own
- mov a, !Init+y
  cmp a, #$FF
  beq +
  mov $F2, a
  inc y
  mov a, !Init+y
  mov $F3, a
  inc y
  bra -
+ mov x, #0                     ; the voices: level by GAIN, all begin
- mov a, x
  xcn a
  or a, #4
  mov $F2, a
  mov $F3, #0                  ; (a sample that loops: one without would end the voice)
  or a, #5
  mov $F2, a
  mov $F3, #0
  or a, #7
  mov $F2, a
  mov $F3, #0
  inc x
  cmp x, #8
  bne -
  mov LAST, $F4
.IFDEF DRUMS
  mov SNOM, #124
.ENDIF
  call !Load                    ; first the data, three bytes at a time, in the main processor's idle moments (SoundMore)
  mov $FA, #133                 ; 8000 / 133 = 60.2 steps a second (the original's driver: 60.3)
  mov $F1, #$01
Loop:
  call !Played
.IFDEF DRUMS
  mov a, DST
  beq +
  call !DRCODE
+
.ENDIF
  mov $F2, #$7C                 ; has the voice come round to the beginning of its store? then what is there is known exactly (pitch and clock do not agree to the last digit)
  mov a, $F3
  and a, #$40
  beq +
  mov $F3, a
  cmp SON, #2
  bne +
  mov a, SNEW
  bne +
  mov a, SWB
  mov y, #30
  cmp WHOLE, #0
  beq @many
  mov y, #17
@many:
  mul ya
.IFDEF DRUMS
  call !EXTRA
.ELSE
  movw SFILL, ya
.ENDIF
+ mov a, $F4
  cmp a, $F4
  bne Loop
  cmp a, LAST
  beq +
  mov y, $F5
  mov PAR, $F6
  cmp a, $F4
  bne Loop
  mov STM, a                    ; a command has the number after EXP. Any other is a line of a chunk: one that began while we were busy, or an old one once more
  setc
  sbc a, EXP
  cmp a, #1
  beq @number
@late:                          ; until it is over
  mov y, #40
  mov a, $F4
- cmp a, $F4
  bne @late
  dbnz y, -
  mov y, $F5
  mov PAR, $F6
  mov STM, a
  setc
  sbc a, EXP
  cmp a, #1
  beq @number                   ; meanwhile a command came
  mov LAST, STM
  cmp a, #53                    ; 2 to 52: a chunk we missed, the main processor has counted it. Else it was an old one, sent again by HDMA because a picture took too long
  bcs @old
  cmp a, #2
  bcc @old
  clrc
  adc EXP, #52
  mov SYNC, #1
@old:
  mov $F4, EXP
  jmp !Loop
@number:
  mov LAST, STM
  mov EXP, STM
  mov a, y
  cmp a, #$9F
  bne @command
  mov a, SOK
  push a
  call !Burst
  mov SYNC, #1
  pop a
  cmp a, SOK                    ; (a chunk that did not arrive comes again, and its sound with it)
  beq @nosound
  mov a, PAR
  beq @nosound
  call !Command
@nosound:
  jmp !Loop
@command:
  mov SYNC, #1
  call !Command
  mov $F4, LAST
+ mov a, $FD
  clrc
  adc a, PEND
  mov PEND, a
  beq @no
  mov a, SON                    ; with the streamed voice the steps come right after what the main processor sends in every picture: at another time they would meet its chunks,
  beq @run                      ; and as both come 60 times a second, for seconds on end
  mov a, SYNC
  bne @run
  cmp PEND, #3
  bcs @run
@no:
  jmp !Loop
@run:
  mov SYNC, #0
- call !Step
  dec PEND
  bne -
  jmp !Loop

Played:                         ; the streamed voice: counts the blocks it has played
  cmp SON, #2
  bne +
  mov a, $FE                    ; since the last look
  beq +
  mov STM, a
.IFDEF DRUMS
  mov a, DWT
  setc
  sbc a, STM
  mov DWT, a
  bcs @sooner
  dec DWT+1
@sooner:
.ENDIF
  mov a, SFILL
  setc
  sbc a, STM
  mov SFILL, a
  mov a, SFILL+1
  sbc a, #0
  mov SFILL+1, a
  bcs +
  call !StreamDry
+ ret

.IFNDEF DRUMS
Bell:                           ; command $8D: sample 46 once, on the eighth voice: the bell of area $46 (in its set only), 8000 values a second
  mov TWOV, #0
  mov $F2, #$70
  mov a, !$0ABC-5               ; (its level lies in the free entry before it)
  mov $F3, a
  mov $F2, #$71
  mov $F3, a
  mov $F2, #$72
  mov $F3, #$00
  mov $F2, #$73
  mov $F3, #$04
  mov $F2, #$74
  mov $F3, #46
  mov $F2, #$75
  mov $F3, #0
  mov $F2, #$77
  mov $F3, #127
  mov $F2, #$4C
  mov $F3, #$80
  ret
.ENDIF
NewData:
.IFDEF TWO                      ; (Ys II with drums: no room for all of it here)
  call !EXTRA+9
.ELSE
                                ; command $8C: other sounds (Ys II has a set for every area). The six voices are silent, the streamed one plays on from its store
  mov x, #11
  mov a, #0
- mov ACT+x, a
  mov LEV+x, a
  mov COPY+x, a
  dec x
  bpl -
  mov y, #7
- mov $F2, y                    ; GAIN of the voices 0-5
  mov $F3, #0
  mov a, y
  clrc
  adc a, #$10
  mov y, a
  cmp a, #$67
  bne -
.IFNDEF DRUMS
  mov a, TWOV
  bne +
  mov $F2, #$77                 ; and of the bell's
  mov $F3, #0
+
.ENDIF
  mov NMASK, #0
  mov $F2, #$3D
  mov $F3, #0
  mov FADE, #0
  mov DUCK, #0
.ENDIF
  mov $F4, LAST                 ; ready
.IFDEF DRUMS                    ; command $8E: a part of the memory: how many threes, where to, the threes. (A piece of the chip's own spoils the front of the drums: they are not heard then. What comes to their program ends them)
  call !Triple
  mov HEAD, $F5
  mov HEAD+1, $F6
  decw HEAD                     ; (the place counts as one)
  mov $F4, LAST
  call !Triple
  mov PTR, $F5
  mov PTR+1, $F6
  mov $F4, LAST
.IFDEF TWO                      ; an area's sounds ($0A00, $0B00) leave the piece in the slot as it is: it goes on after them
  mov a, PTR+1
  cmp a, #$0B
  beq @keep
  cmp a, #$0A
  bne @ends
  mov a, PTR
  beq @keep
@ends:
  call !MusicStop
@keep:
.ENDIF
  mov a, DST
  beq @place
  mov DST, #2
  cmp PTR+1, #DRCODE>>8
.IFDEF TWO                      ; (the player and its head come: another piece's set)
  bne @place
.ELSE
  bcc @place
.ENDIF
  mov DST, #0
@place:
  cmp SON, #2                   ; (the stream has to be looked after)
  beq @slow
  call !EXTRA+3
  mov EXP, LAST
  bra @there
@slow:
  call !LoadThrees
@there:
.IFDEF TWO
  mov DUSED, #$3F               ; other waves lie there: every voice has to begin again when a track takes it
  call !MusicDirty
.ENDIF
.ELSE
  call !Load
.ENDIF
  mov a, $FD
  mov PEND, #0
  ret

Load:                           ; the data, three bytes at a time; the first three: how many there are
  mov PTR, #$00
  mov PTR+1, #$0A
  call !Triple
  mov HEAD, $F5
  mov HEAD+1, $F6
  mov $F4, LAST
.IFDEF DRUMS
  call !LoadThrees
  mov $F2, #$4C                 ; the samples are there: all voices begin
  mov $F3, #$3F
  ret
LoadThrees:
.ENDIF
@load:
  call !Triple
  mov y, #0
  mov a, $F5
  mov [PTR]+y, a
  inc y
  mov a, $F6
  mov [PTR]+y, a
  inc y
  mov a, $F7
  mov [PTR]+y, a
  mov $F4, LAST
  clrc
  adc PTR, #3
  adc PTR+1, #0
  decw HEAD
  bne @load
  mov EXP, LAST
.IFNDEF DRUMS
  mov $F2, #$4C                 ; the samples are there: all voices begin
  mov $F3, #$3F
.ENDIF
  ret

Triple:                         ; waits for the next three bytes
  call !Played
  mov a, $F4
  cmp a, LAST
  beq Triple
  mov LAST, a
  ret

Step:
  call !StreamStep
  mov a, FADE                   ; the music fades: every so often a level less, after 30 it is over
  beq @tracks
  clrc
  adc a, FACC
  bpl +
  inc DUCK
  push a
  call !MusicDirty
  pop a
  and a, #$7F
+ mov FACC, a
  cmp DUCK, #$1E
  bcc @tracks
  call !MusicStop
@tracks:
  mov x, #11
@track:
  mov a, ACT+x
  beq @next
  mov a, #1
  cmp x, #6
  bcc +
  mov a, #2
+ and a, PAUSE
  bne @next
  mov a, WAIT+x
  beq +
  dec WAIT+x
  bra @next
+ call !Track
@next:
  dec x
  bpl @track

; --- to the voices: each belongs to its effect track or else to its music track
  mov VOICE, #5
@voice:
  mov a, VOICE
  mov x, a
  mov a, ACT+6+x
  beq +
  mov a, x
  clrc
  adc a, #6
  mov x, a
+ mov a, DIRTY+x
  beq @done
  mov a, #0
  mov DIRTY+x, a
  mov a, VOICE
  xcn a
  mov $F2, a                    ; volumes
  mov a, VL+x
  mov $F3, a
  inc $F2
  mov a, VR+x
  mov $F3, a
  inc $F2                       ; pitch
  mov a, PITL+x
  mov $F3, a
  inc $F2
  mov a, PITH+x
  mov $F3, a
  inc $F2                       ; sample: heard when the wave begins again
  mov a, SMP+x
  mov $F3, a
  mov y, VOICE                  ; noise
  mov a, !Bits+y
  mov BIT, a
  mov a, NOI+x
  beq @wave
  and a, #$1F
  or a, #$20
  mov NRATE, a
  mov a, NMASK
  or a, BIT
  bra +
@wave:
  mov a, BIT
  eor a, #$FF
  and a, NMASK
+ mov NMASK, a
.IFDEF DRUMS
  call !Again
.ENDIF
  mov a, ACT+x                  ; level: none for a track that is over or stands still
  beq @silent
  mov a, #1
  cmp x, #6
  bcc +
  mov a, #2
+ and a, PAUSE
  bne @silent
  mov a, LEV+x
  cmp x, #6
  bcs @level
  setc
  sbc a, DUCK
  bcs @level
@silent:
  mov a, #0
@level:
  mov y, a
  mov a, !Gains+y
  mov TMP, a
  mov a, VOICE
  xcn a
  or a, #7
  mov $F2, a
  mov $F3, TMP
@done:
  dec VOICE
  bmi +
  jmp !@voice
+
  mov $F2, #$3D
  mov $F3, NMASK
  mov a, NRATE
  beq +
  mov $F2, #$6C
  mov $F3, a
+ ret

.IFDEF DRUMS
Again:                          ; a drum had this voice, and now a track wants it: the wave begins again
  mov a, DUSED
  and a, BIT
  beq +
  mov a, ACT+x
  beq +
  mov $F2, #$4C
  mov $F3, BIT
  mov a, DUSED
  eor a, BIT
  mov DUSED, a
+ ret
.ENDIF
Track:                          ; X = track: reads on until this step is over
  mov a, PL+x
  mov PTR, a
  mov a, PH+x
  mov PTR+1, a
@next:
  call !Fetch
  cmp a, #$20
  bcs +
  mov LEV+x, a
  bra @over
+ cmp a, #$40
  bcs +
  and a, #$1F
  mov LEV+x, a
  bra @change
+ cmp a, #$80
  bcs +
  and a, #$3F
  mov WAIT+x, a
  bra @end
+ cmp a, #$C0
  bcs @more
  and a, #$3F
  mov PITH+x, a
  call !Fetch
  mov PITL+x, a
@change:
  mov a, #1
  mov DIRTY+x, a
  bra @next
@over:
  mov a, #1
  mov DIRTY+x, a
@end:
  mov a, PTR
  mov PL+x, a
  mov a, PTR+1
  mov PH+x, a
  ret
@more:
  bne +
  call !Fetch
  mov SMP+x, a
  bra @change
+ cmp a, #$C1
  bne +
  call !Fetch
  mov VL+x, a
  call !Fetch
  mov VR+x, a
  bra @change
+ cmp a, #$C2
  bne +
  call !Fetch
  or a, #$80
  mov NOI+x, a
  bra @change
+ cmp a, #$C3
  bne +
  mov a, #0
  mov NOI+x, a
  bra @change
+ cmp a, #$C5
  bne +
  call !Fetch                   ; a part that was there before
  push a
  call !Fetch
  push a
  call !Fetch
  mov COPY+x, a
  mov a, PTR
  mov RL+x, a
  mov a, PTR+1
  mov RH+x, a
  pop a
  mov PTR+1, a
  pop a
  mov PTR, a
  jmp !@next
+ cmp a, #$C7
  bne +
  call !Fetch
  push a
  call !Fetch
  mov PTR+1, a
  pop a
  mov PTR, a
  jmp !@next
+ mov a, #0                     ; the end; the voice goes back to the music
  mov ACT+x, a
  mov LEV+x, a
  inc a
  mov DIRTY+x, a
  cmp x, #6
  bcc +
  mov DIRTY-6+x, a
+ ret

Fetch:                          ; -> A = the next byte
  mov a, COPY+x
  beq @plain
  dec COPY+x
  bne @plain
  mov y, #0                     ; the last byte of a repeated part: then on behind the place that asked for it
  mov a, [PTR]+y
  push a
  mov a, RL+x
  mov PTR, a
  mov a, RH+x
  mov PTR+1, a
  pop a
  ret
@plain:
  mov y, #0
  mov a, [PTR]+y
  incw PTR
  cmp a, #0
  ret

Command:                        ; A = number, or $80 all quiet, $81 music off, $82 effects off, $83 $84 $85 music, effects, both stand still, $86 $87 $88 both, music,
  cmp a, #$60                   ; effects go on, $89 music fades, $8A music lower, $8B music as before
  bcs +
  jmp !Play
+ cmp a, #$FF
  bne +
  mov $F2, #$6C                 ; back to the chip's own loader
  mov $F3, #$E0
  mov $F1, #$80
  jmp !$FFC0
+ cmp a, #$90
  bcc +
  jmp !Stream
.IFDEF DRUMS
+ cmp a, #$8E
  bne +
  jmp !NewData
.IFDEF TWO
+ cmp a, #$8D
  bne +
  jmp !EXTRA+6
.ENDIF
+ cmp a, #$8F
  bne +
  mov a, PAR
  beq @nodrums
  jmp !DRCODE+3
@nodrums:
  mov DNX, #0
  mov SNOM, #124
  ret
.ELSE
+ cmp a, #$8D
  bne +
  jmp !Bell
.ENDIF
+ bcs @no
  setc
  sbc a, #$80
  bcc @no
  asl a
  mov x, a
  jmp [!@table+x]
@no:
  ret
@table:
  .dw @all, MusicStop, EffectStop, @p1, @p2, @p3, @c3, @c1, @c2, @fade, @lower, @normal, NewData
@all:
  call !MusicStop
  jmp !EffectStop
@p1:
  or PAUSE, #1
  bra @dirty
@p2:
  or PAUSE, #2
  bra @dirty
@p3:
  or PAUSE, #3
  bra @dirty
@c3:
  and PAUSE, #0
  bra @dirty
@c1:
  and PAUSE, #2
  bra @dirty
@c2:
  and PAUSE, #1
@dirty:
  mov x, #11
  mov a, #1
- mov DIRTY+x, a
  dec x
  bpl -
  ret
@fade:
  mov FADE, #12
  mov FACC, #0
  mov DUCK, #0
  bra MusicDirty
@lower:
  mov DUCK, #5
  bra MusicDirty
@normal:
  mov DUCK, #0
MusicDirty:
  mov x, #5
  mov a, #1
- mov DIRTY+x, a
  dec x
  bpl -
  ret
MusicStop:
  mov x, #5
  bra +
EffectStop:
  mov x, #11
+ mov y, #6
- mov a, #0
  mov ACT+x, a
  mov LEV+x, a
  inc a
  mov DIRTY+x, a
  dec x
  dbnz y, -
  cmp x, #5                     ; effects off: the music's voices are heard again
  beq MusicDirty
  mov FADE, #0
  mov DUCK, #0
  ret

Play:
  asl a
  mov y, a
  mov a, !HEADS+1+y
  beq @end                      ; there is no such sound
  mov HEAD+1, a
  mov a, !HEADS+y
  mov HEAD, a
  cmp y, #$24                   ; below $12: music, instead of the one that plays
  bcs +
  call !MusicStop
+ mov y, #0
@track:
  mov a, [HEAD]+y
  bmi @end
  mov x, a
  inc y
  mov a, [HEAD]+y
  mov PL+x, a
  inc y
  mov a, [HEAD]+y
  mov PH+x, a
  inc y
  mov a, #0
  mov WAIT+x, a
  mov COPY+x, a
  mov LEV+x, a
  mov NOI+x, a
  inc a
  mov ACT+x, a
  mov DIRTY+x, a
  bra @track
@end:
  ret

; --- the streamed voice
Stream:                         ; $90 begins (port 2: divider), $91 silent, $92 fades (port 2: how fast), $93 full volume, $94 stops where it is, $95 goes on
  cmp a, #$90
  bne +
.IFDEF DRUMS
  mov DST, #0
  mov a, DNX
  beq @without
  call !DRCODE+6
@without:
.ENDIF
  mov a, PAR
  and a, #$7F
  mov SDIV, a
  mov a, PAR
  asl a
  mov a, #0
  rol a
  mov WHOLE, a
  mov a, #0
  mov SOK, a
  mov SPAU, a
  mov $F5, a
  mov $F6, a
  mov SWB, a
  mov SWP, #RING&255
  mov SWP+1, #RING>>8
  mov SBK, #14
  cmp WHOLE, #0
  beq @book
  mov SBK, #0
@book:
  mov BKP, #BOOK&255
  mov BKP+1, #BOOK>>8
  call !StreamFull
  jmp !StreamDry
+ cmp a, #$91
  bne +
  call !StreamDry
  mov SON, #0
  ret
+ cmp a, #$92
  bne +
  mov SFAD, PAR
  ret
+ cmp a, #$93
  beq StreamFull
  cmp a, #$94
  bne +
  mov SPAU, #1
  mov $F1, #$01
  mov $F2, #$67
  mov $F3, #0
  mov $F2, #$62                 ; pitch 0: the voice stands still
  mov $F3, #0
  mov $F2, #$63
  mov $F3, #0
  mov a, TWOV
  beq @alone
  mov $F2, #$77
  mov $F3, #0
  mov $F2, #$72
  mov $F3, #0
  mov $F2, #$73
  mov $F3, #0
@alone:
  ret
+ cmp a, #$95
  bne +
  mov SPAU, #0
  call !StreamFull
  cmp SON, #2
  bne +
  jmp !StreamGo
+ ret
StreamFull:
  mov SFAD, #0
  mov SVOL, #0
.IFDEF DRUMS
  mov SVOL+1, SNOM
.ELSE
  mov SVOL+1, #124
.ENDIF
                                ; (the pieces are at 0.9: with this the disc is as loud as by MSU-1)
StreamVol:
  mov $F2, #$60
  mov $F3, SVOL+1
  mov $F2, #$61
  mov $F3, SVOL+1
  mov a, TWOV
  beq +
  mov a, SVOL+1
  lsr a
  mov $F2, #$70
  mov $F3, a
  mov $F2, #$71
  mov $F3, a
+ ret
StreamDry:                      ; nothing left (or nothing yet): silent until there is some again; it will begin where the next chunk goes
  mov $F2, #$67
  mov $F3, #0
  mov a, #$40
  mov y, TWOV
  beq +
  mov $F2, #$77
  mov $F3, #0
  mov TWOV, #0
  mov a, #$C0
+ mov $F2, #$5C
  mov $F3, a
  mov $F1, #$01
  mov SON, #1
  mov SFILL, #0
  mov SFILL+1, #0
  mov $F6, #0
  mov a, SWP
  mov !$0ABC, a                 ; sample 47
  mov a, SWP+1
  mov !$0ABD, a
  mov a, #RING&255
  mov !$0ABE, a
  mov a, #RING>>8
  mov !$0ABF, a
  ret
StreamGo:                       ; pitch, level and the clock of the blocks
  mov a, SDIV
  mov x, a
  mov $F2, #$62
  mov a, !PitchL-10+x
  mov $F3, a
  mov $F2, #$63
  mov a, !PitchH-10+x
  mov $F3, a
  mov a, TWOV
  beq +
  mov $F2, #$72
  mov a, !PitchL-10+x
  mov $F3, a
  mov $F2, #$73
  mov a, !PitchH-10+x
  mov $F3, a
  mov $F2, #$77
  mov $F3, #127
+ mov $F2, #$67
  mov $F3, #127
  mov $FB, SDIV
  mov $F1, #$03
  ret
StreamStep:                     ; 60 times a second
  mov a, SNEW
  beq +
  dec SNEW
+
  mov a, SFAD
  beq @start
  mov STM, a
  mov a, SVOL
  setc
  sbc a, STM
  mov SVOL, a
  mov a, SVOL+1
  sbc a, #0
  mov SVOL+1, a
  bcs +
  mov SVOL+1, #0
  mov SFAD, #0
+ call !StreamVol
@start:
  cmp SON, #1
  bne @end
  mov a, SPAU
  bne @end
  mov a, SFILL+1
  bne +
  cmp SFILL, #170
  bcc @end
+ mov $F2, #$5C
  mov $F3, #0
  mov $F2, #$64
  mov $F3, #47
  mov $F2, #$65
  mov $F3, #0
  mov $F2, #$78                 ; does the bell still ring?
  mov a, $F3
  bne +
  mov TWOV, #1
  mov $F2, #$74
  mov $F3, #47
  mov $F2, #$75
  mov $F3, #0
+ call !StreamVol
  call !StreamGo
  mov a, #$40
  mov y, TWOV
  beq +
  mov a, #$C0                   ; both in the same moment: they add up exactly
+ mov $F2, #$4C
  mov $F3, a
  mov SON, #2
  mov SNEW, #4
@end:
  mov a, SFILL+1                ; how much there is, in 16 blocks
  mov STM, a
  mov a, SFILL
  lsr STM
  ror a
  lsr STM
  ror a
  lsr STM
  ror a
  lsr STM
  ror a
  mov $F6, a
  ret
Burst:                          ; 153 bytes, three with every line of the picture: 65 cycles each
  clrc
  adc EXP, #51                  ; what port 0 will be at the end
  mov x, #0
  mov y, #0
  mov TMP, #8
@first:
  mov a, $F4
  cmp a, LAST
  bne @got
  dbnz y, @first
  dbnz TMP, @first
  bra @lost
@got:
  movw ya, $F5
  mov !RX+x, a
  inc x
  mov a, y
  mov !RX+x, a
  inc x
  mov a, $F7
  mov !RX+x, a
  inc x
  inc LAST
  cmp x, #153
  beq @all
  mov y, #20
@wait:
  mov a, $F4
  cmp a, LAST
  bne @got
  dbnz y, @wait
@lost:                          ; no more lines came: this chunk does not count
  mov LAST, $F4
  mov $F4, EXP
  ret
@all:
  inc SOK                       ; it is here: said before the work begins
  mov $F5, SOK
  mov $F4, EXP
  mov a, WHOLE
  bne @whole
  mov a, SBK
  beq @unpack
  dec SBK                       ; a part of the book
  mov y, #0
- mov a, !RX+y
  mov [BKP]+y, a
  inc y
  cmp y, #153
  bne -
  mov a, #153
  mov y, #0
  addw ya, BKP
  movw BKP, ya
  ret
@whole:                         ; 17 blocks as they are
  mov y, #0
- mov a, !RX+y
  mov [SWP]+y, a
  inc y
  cmp y, #153
  bne -
  mov a, #153
  mov y, #0
  addw ya, SWP
  movw SWP, ya
  inc SWB
  cmp SWB, #104
  bne +
  mov a, !RING+104*153-9        ; the last block of the store leads back to its beginning
  or a, #3
  mov !RING+104*153-9, a
  mov SWB, #0
  mov SWP, #RING&255
  mov SWP+1, #RING>>8
+ mov y, #0
  mov a, #17
  addw ya, SFILL
  movw SFILL, ya
  ret
@unpack:                        ; 30 blocks, about 200 cycles each
  mov UBL, #30
  mov x, #0
@block:
  mov y, #0
  mov a, !RX+x
  inc x
  mov UBK, a
  and a, #$FC
  mov [SWP]+y, a
  inc y
  mov a, UBK
  and a, #3
  asl a
  clrc
  adc a, #BOOK>>8
  mov !@first_+2, a             ; (the book's address in the two instructions below)
  inc a
  mov !@second_+2, a
@group:
  mov a, !RX+x
  inc x
  mov UX, x
  mov x, a
@first_:
  mov a, !BOOK+x
  mov [SWP]+y, a
  inc y
@second_:
  mov a, !BOOK+256+x
  mov [SWP]+y, a
  inc y
  mov x, UX
  cmp y, #9
  bne @group
  mov y, #0
  mov a, #9
  addw ya, SWP
  movw SWP, ya
  dbnz UBL, @block
  inc SWB
  cmp SWB, #59
  bne +
  mov a, !RING+59*270-9         ; the last block of the store leads back to its beginning
  or a, #3
  mov !RING+59*270-9, a
  mov SWB, #0
  mov SWP, #RING&255
  mov SWP+1, #RING>>8
+ mov y, #0
  mov a, #30
  addw ya, SFILL
  movw SFILL, ya
  ret
PitchL:                         ; 16384 / divider, for 10 to 28
  .db $66, $D1, $55, $EC, $92, $44, $00, $C3, $8E, $5E, $33, $0C, $E8, $C8, $AA, $8F, $76, $5E, $49
PitchH:
  .db $06, $05, $05, $04, $04, $04, $04, $03, $03, $03, $03, $03, $02, $02, $02, $02, $02, $02, $02

Bits:
  .db 1, 2, 4, 8, 16, 32
Gains:                          ; the original's 32 levels are 1.5 dB apart
  .db 0, 1, 1, 1, 1, 1, 2, 2, 2, 3, 3, 4, 5, 6, 7, 8, 10, 11, 13, 16, 19, 23, 27, 32, 38, 45, 54, 64, 76, 90, 107, 127
Init:                           ; registers of the whole chip: volume, no echo, samples' directory at $0A00
  .db $6C, $20, $0C, $7F, $1C, $7F, $2C, 0, $3C, 0, $4D, 0, $2D, 0, $3D, 0, $5D, $0A, $5C, 0, $FF
.ENDS
