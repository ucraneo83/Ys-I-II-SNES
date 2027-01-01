; variables of the sound chip's program that src/drums.spc uses too
.DEFINE DST   $DE              ; the drums: 0 none, 1 played, 2 not heard, but they count on
.DEFINE DNX   $DF              ; the next piece has some
.DEFINE DPT   $E0              ; the next stroke
.DEFINE DWT   $E2              ; blocks until then
.DEFINE DUSED $E4              ; voices a drum has used: a track that takes one has to begin it again
.DEFINE SNOM  $E5              ; the stream's full level
.DEFINE DERR  $EA              ; the part of a block (of 256) by which the voice is behind the timer
.DEFINE EXTRA $0B00            ; src/extra.spc
.DEFINE DT1   $E6
.DEFINE DT2   $E7
.DEFINE DT3   $E8
