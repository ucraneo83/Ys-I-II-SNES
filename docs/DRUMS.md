# The CD's drums on the sound chip: plan (2026-12-31)

The looped pieces lose their treble in the compression, the drums most of all. The approved way (docs/RESUME.md, samples 3): the drum sounds are solved out of the recording (`tools/drums`), the chip plays them itself, the streamed
recording has them taken out. Approved as samples: "First Step Toward Wars" (field, piece 3: 14 sounds, 28.0 KB, 913 strokes, 3 voices) and "Palace of Destruction" (piece 5: 9 sounds, 17.4 KB, 796 strokes, 3 voices). Nothing of this is in a game yet.

## Memory of the sound chip in Ys I today (measured: `tools/drums/sndmem.py`)
| from | what | bytes |
|---|---|---|
| $0200 | program | 2.0 KB |
| $0A00 | directory, heads, 29 wave samples (1.3 KB) | 2.3 KB |
| | tracks of the effects | 12.5 KB |
| | tracks of the chip's eight own pieces, never more than one at a time | 23.0 KB |
| $9E6C | free | 6.3 KB |
| $B700 | books of the packed speech (music of Ys I comes in whole blocks and needs none) | 2.0 KB |
| $BF00 | the chunk that comes in | 0.25 KB |
| $C000 | the stream's store, 59 chunks, three seconds | 15.9 KB |

## Plan for Ys I
1. **Only one of the chip's own pieces lies there** (the largest is 4.9 KB): its track is sent when it begins. That leaves about 24 KB from $5900 to $B700, 26 with the books while music plays.
2. **The drums of the disc's piece lie there** and stay while a village plays its own music, so field, village and back needs no new sending. Another disc piece brings its own: 17 to 28 KB, which has to go within the change of scene.
   The field's 28.0 KB are 2 to 4 KB too many: a shorter store (45 chunks free 3.8 KB) or the low strokes at a lower rate. **The approved sound may not suffer: compare with the sample.**
3. **When a stroke is played hangs on the stream's own blocks**, never on a clock: the chip's pitch is not exact (0.04 % off), and strokes and recording must not drift apart. The list (4 bytes a stroke, about 3.6 KB) lies in the
   cartridge and comes with the chunks, or in the sound chip if there is room.
4. **Voices:** the stream has two (6 and 7). Effects use 5 and 4 most, 3 and 2 seldom, all six only for a few. Drums take 0, 1 and 2, and whatever an effect does not hold; an effect always wins.
5. Loops, pause, menu, fades, speech (its books overwrite), "the same piece goes on" and the MSU-1 files have to stay right.

## Worked out in detail (2026-12-31, 03:15), nothing of it written yet
* **Room:** resident until $4492 (program, directory, heads, samples, effects). The slot for one piece of the chip's own music begins there (4937 bytes at most, piece 02). The drum set of the disc's piece takes $4492 to $BEFF, **31,341 bytes,
  slot and books included**; the field needs 28,017 + 2,740 (913 strokes of 3 bytes) = 30,757: **it fits without touching the stream's store.** The front of a set (what the slot overwrites) holds its rarest samples, the tail (books) another
  one, the middle its head, the strokes and the common samples. A chip piece spoils the front, speech (packed, needs the books) the tail: only that part is sent again.
* **Sending:** as Ys II does with an area's sounds (`SoundNew`, `SoundMore`, `NewData`): the stream plays on from its store of 3 s, the six voices are silent meanwhile. New command $8E = the same with an address; $8F = drums off, on from the
  piece's beginning, muted (counting on), on again. Before a chip piece (number below $12) goes out of the queue, `SoundSend` sends its track if the slot has another; `StrChunk` must not take such a number along. `StrBegin` sends a set if it is
  another one, else its spoiled parts. "The same piece goes on" after a jingle: front again, then on again.
* **When:** `Played` counts the blocks (1.4 ms each); a stroke = blocks since the last one, sound and voice, strength. At every round of the store `Played`'s count is set right (0.04 %): the strokes get the same correction, at most one block a
  round, or they would run away by 0.24 s in ten minutes. The lines of a chunk (3.3 ms) delay a stroke by that much at worst; nothing cancels out by it, the drum only comes later.
* **Voices:** a stroke has one of 0, 1, 2 from `drumplay.py`; if an effect holds it, any other that no effect holds, else it is left out. The tracks' voices were begun once at the start and only change level: one that a drum has used
  must be begun again (KON) with its wave when a track takes it.
* **Loudness (`tools/drums/lev.py`):** today the field is at -18.6 dB (CD -20.2). The loudest strokes already use a voice's full level (127); for the approved balance the stream goes down from 124 to about 84: -19.6 dB together. The strokes
  follow the stream's level (fades).
* **The beginning:** the strokes are solved for one loop, from 2 s before the place where it is cut (field: 6.5 s). What lies before is heard at every entry and must have its strokes too: `cutintro.py` -> `in/tNi.wav`, to be separated (Demucs)
  with the others, then the known sounds looked for in it, not new ones solved.
* **Reproducible:** `drumplay.py 3` with `approved/treble_3.npz` and `drums_3.npz` gives `approved/ram.bin` and `d.txt` byte for byte.
* **Order:** (1) `port/snd_conv.py`: the eight pieces each for the slot, (2) `tools/build_drums.py`: sets, strokes in blocks (needs `start`, `ratio`, loop chunk from `tools/build_stream.py`), stream without drums, (3) `sound.spc`, `sound.asm`,
  `stream.asm`, (4) tests, (5) the beginning, (6) ROM to the maintainer.

## Done (2026-12-31, 04:10): both pieces play in the real Ys I, test ROM FAC5F908 is with the maintainer
* Build: `YS_DRUMS=1 YS_PIECES="3 5" YS_BUILD=... bash tools/build.sh code` (without YS_DRUMS as before). `src/drums.spc` (the player, comes with each set), `src/extra.spc` ($0B00: clock correction, fast loader), `src/drums.asm` (what has to be
  sent), `port/build_drums.sh`, `tools/build_drums.py` (sets), `tools/mkrom.py` (into the gaps of the cartridge: 71 KB used, 303 KB left; Ys II has nearly 1 MB of gaps).
* Against the approved samples, with the console's speed taken out (0.08 %): every band within 0.7 dB (measured from 40 Hz to 14 kHz), course 0.93 to 0.97 but for 0.85 at 4 to 5.3 kHz (field) and 0.90 to 0.99 (Palace); strokes against the
  recording -0.4 to -0.9 ms, spread 1.6 ms, the same in the second pass. Level: field -19.7 dB (before -18.6), Palace -17.1 (-15.5).
* The clocks: the timer counts 0.54 blocks too many in a round of the store; the strokes take exactly that (`Round`). Taking over the store's own correction made them late by up to 8 ms: it is noticed late when a chunk is coming in.
* A set goes to the chip while the picture is black, the game waits for it: 0.9 s (28 KB). Field, village and back: nothing to send but what the village's piece spoiled. After a jingle the drums are back in 7 pictures.
* The beginnings: no separation needed. `intro.py PIECE A SOUND:BAR,...` finds the known sounds in the recording; the 6 s that beginning and loop have in common are the check (snare and bass drum all found). `introdo.py` builds them in,
  `off.py` says whether they are really gone from the recording (what is left must not be like the drums: 0.00 and 0.04), `introfit.py` how strong each sound is there.
* Played: a3, b1, c1, d1, e1, i1, j1 (changes of scene right; drums on in 10494 of 10572 pictures of d1); bosses 59, 60 and 56 steps a second (b1, l4, d1; on the build with drums); saved games of AF684043 go on.
* **Next:** Demucs for the other 16 pieces (`sepall.py`), each: `drums2.py`, `treble.py N 5 real`, `loo.py`, `drumplay.py`, `intro.py`; then Ys II (its own sets of sounds, packed streams with books, lower rates: the plan has to be made).

## Tests before a ROM goes out
The recorded sound of the game against the approved sample (course, bands, strokes), ten minutes for drift, every effect during the piece, changes of scene (`test/run_music.sh`), speed (`test/run_boss_speed.sh`), the Snes9x core, saved games.

## Ys II: there is room (measured 2026-12-31, `tools/drums/sndmem2.sh`)
Its 15 sets of sounds, one per area, end between $2AA3 and $B662; the books of the packed streams begin at $B700 and are needed while the music plays (so the back of a drum set cannot lie there). Free for drums without any change: 30 to 36 KB
in ten sets, 25.5 KB in one. The other four: 22.1, 27.3 and 23.9 KB if the chip's own pieces lie there one at a time as in Ys I, and 13.7 KB in the one with 24.9 KB of effects.
Different from Ys I: a new area brings its sounds AND may bring another piece (both have to be sent; the drums must lie behind the area's sounds, so their place differs: the set has to be made for the place, or lie at a fixed one from about
$5800 on); chunks of 30 blocks; dividers 12 to 17, so the correction of the clocks (`Round`: 138 of 256 blocks a round) and the pitch differ per piece; the store holds 59 chunks of 30.

## The other pieces: ready to go once they are separated (2026-12-31)
* `tools/drums/pieces.py`: one table for all scripts (cut, loop, steps, first step), measured with `grid.py` for Ys I's eight pieces: 4 has 384 steps, 6 576, 7 540, 17 384, 18 1024, 19 432; and for Ys II's ten.
* `tools/drums/kinds.py`: the strokes sorted by sound, from the separated drums. `note_drums.py` listened to the whole recording and took notes of the melody for drums in piece 4. Checked against the two approved pieces: Palace all 69 snare
  strokes and all 166 of the bass drum (in three groups), field 115 of 117 and 65 of 65, no group mixes the two by more than 2 strokes.
* `drums2.py`, `hatlook.py`, `hatsame.py`, `treble.py`, `drumplay.py`, `intro.py`, `steady.py`, `song.py` take any piece now. The approved files of 3 and 5 stay as they are: they are not made again (`drums2.py` got its last refinement after Palace).

## All of Ys I's songs in the game (2026-12-31, 07:30; build with YS_PIECES="3 4 5 7 17 19", 163 KB in the gaps, 211 KB left)
* **Whole pieces instead of beginning and loop apart:** `join.py` joins the separated beginning and loop to one recording from the track's first sample (alike 0.98 to 1.00 where they meet); every script then works on the whole piece,
  `intro.py`, `introdo.py` and `introfit.py` were only for 3 and 5. The way: `sepall.py N Ni`, `join.py N`, `work/drums/chain.sh N` (kinds, drums2, hatlook, hatsame, treble real, loo write, instem write, drumplay), `hyb.sh N NAME`
  (recording without the drums, stream, sample, stream's level = 0.70 times what it prints: 0.697 for 3, 0.710 for 5), `port/lab/inst.sh N`, build.
* `instem.py`: is a returning sound a drum? Notes of the melody return exactly too. Drums are in the separated drums (approved ones 0.26 and more, melody notes 0.03 and less) or keep to the beat.
* `worth.py`: 6 (mines) has no drums, 18 (top of the tower, before the last battle) soft hand drums without treble: both keep today's sound, nothing to win. All others: 32 to 98 % of what the compression loses is drums.
* At most 15 sounds: those with the least treble stay in the recording.
* `build_stream.py` YS_CUT: beginning and loop are chosen on the recording WITH its drums; without them 4 and 7 were cut elsewhere and did not fit the cartridge's table.
* Game (Snes9x) against the sample: every band within 1.1 dB, drums -0.4 to -0.9 ms against the recording. Against the CD the treble above 8 kHz was 26 to 32 dB short, now 5 to 7. As played: first boss, tower, last battle: drums on in all pictures of
  their songs but the time their set needs. A song that begins in the middle of a scene (boss, last battle) waits 1.2 s for its set, then begins whole; the console's CD drive needed 1.7 s.
* The scene's song is byte 4 of its map header (no 19 there: the last battle's 19 is started by its script after the speech, 17 by every boss).

* Bosses on this build (`YS_B1=... test/run_boss_speed.sh NAME`): b1 59.8, d1 55.3, g3 60.0, l4 60.0, m2 59.2, p3 59.0 steps a second (p4, the last fight, was given as 60.0 here: wrong, the test had measured his speech; see "Speed of the last fight" in PORT.md), none slower than on the released build by more than the player's own chance.
* **Quiet pieces (08:05):** a stroke's level is the stream's times 3 (at most 255): below a stream level of 85 the strokes were too quiet, by 1.2 dB in 7 and 17 (74). The factor now comes with the set (3, or 4 below 80): 5.3 to 14 kHz against the sample -0.2 to -0.4 dB instead of -1.1; the others as before. Build **36E060AB**.
* `tools/build.sh` builds with drums if ~/ys/drums has the material (28596352 at first, then 36E060AB); `YS_DRUMS=0` gives the released AF684043 byte for byte.

## Plan for Ys II (2026-12-31, 08:15; nothing of it written yet). The drums of all ten pieces are solved
| piece | areas (scenes) | samples | strokes |
|---|---|---|---|
| 8 | 36 (02) | see tmp8 | |
| 9 | 36, 38 | 29.1 KB | 581 |
| 10 | 36, 38 | 2.5 KB | 664 |
| 11 | 3A | 30.5 KB | 643 |
| 12 | 3C, 3E | 30.4 KB | 725 |
| 13 | 42, 44, 50 | 19.6 KB | 840 |
| 14 | 48, 4A | 30.5 KB | 695 |
| 15 | 46 (belfry) | 30.2 KB | 1185 |
| 16 | 4E | 13.7 KB | 745 |
| 17 | every boss | 26.7 KB | 626 |
| 20 | started by a script | 29.2 KB | 2619 |

(`tools/drums/fit2.py`: the song of every scene. Areas 34, 40, 4C have only the chip's own music.)
1. **One fixed place for all areas:** directory, heads, samples and EFFECTS of an area's set end below about $2940 in all areas but the belfry (effects 2.3 to 5.9 KB). There: the player (`DRCODE`, $140) and its head, which nothing overwrites, then the slot, up to
   $B700 (the books of the packed streams stay): 36 KB. The chip's own pieces come one at a time to the slot's beginning as in Ys I (the largest, 0D of the village, 16.3 KB, spoils so much of a drum set). A new area's sounds do not touch the drums: the same
   piece goes on with them.
2. **Belfry:** the bell's sample (about 20 KB) goes to the top of the slot ($B700 minus its length). That leaves 13 KB for piece 15: its loudest treble sounds, everything else stays in the recording.
3. **Piece 20:** 2619 strokes are 7.9 KB: the low strokes without treble stay in the recording (289 + 25 + 173 + 201 ...), or the strokes come packed.
4. **Clock:** the correction in `Round` is a constant for divider 11 and a store of 104 x 17 blocks; here dividers 12 to 17 and 59 x 30 (17: whole blocks). Per piece: blocks a round x (1 - pitch / (16384 / divider)) x 256, with its sign; into the set's head.
5. **Program:** Ys II's has 1974 of 2048 bytes and needs `NewData` and the bell besides: more of it to $0B00 (`src/extra.spc`).
6. The build: `port/snd_conv.py` with YS_SLOT per area set, `tools/snd_sets.py`, `tools/build_drums.py` for chunks of 30 blocks, `YS_CUT` for the streams, `mkrom.py` (1 MB of gaps), hooks of `src/drums.asm` in Ys II.
* 08:46: Ys II with drums runs (~/ys/ii/dr2): p3 and p6 as played: music right at every change, drums on in every picture of the pieces but during an item's jingle. Speeds, all effects of all areas, the belfry and the whole playthrough are still to come.

## Ys II: done and measured (2026-12-31, 09:25; build with 11 pieces, 536 KB in the gaps, 584 KB left)
* As planned above, with one improvement: **the chip's own pieces have their own waves** (samples 48 on, header, waves and tracks at the slot, `YS_OWN` in `port/snd_conv.py`), an area's sounds come in two blocks around those places ($0A00 and $0B00). So the chip's own music
  goes on when an area changes (the maintainer's rule; in A6EEC303 it began again between the village and the small shrine), and every piece is on the cartridge once. An area's sounds now take 6 to 12 pictures (belfry with its bell 45); before up to 149.
* Program 2034 of 2048 bytes, `src/extra.spc` 214 of 256.
* Against the CD (Snes9x): 6 to 9 kHz -2 to -5 dB (before -18 to -51), 9 to 14 kHz -3.5 to -8 (before -30 to -46). Drums against the recording -0.9 ms (13), -0.8 (17), 0 to +0.7 (16) over 80 to 125 s, across the loop: no drift.
* Belfry: four sounds of piece 15 (snare, three hats, 691 strokes) fit beside the bell; the rest stays in the recording.
* `test/run_sound2d.sh BUILD`: every effect of all 15 areas (300) and all 11 own pieces as in the original, 0 wrong. (`YS_ASK`: a set must be asked for after the title has loaded its own; own pieces: the log begins 20 pictures late.)
* **Both games: the old piece is silent at once** when a set of drums has to come for a new one (bosses); it played on without its drums for a second. (`$94` goes before the set.)
* The chip's own music that ends ($81) goes before an area's sounds.
* Ys I, whole playthrough on 36E060AB (08:02 to 09:12): 39 of 39, 175 pictures looked at, music right at every change of scene, drums on but for jingles and sets. One stop at f1: the player walked through a door before he saw its text (`port/play.lua`, "chest" and "exit" know that now).
  After it only: silence before a boss, the closing text ("The story goes on in Ys Book II."; it still said Ys II was to come).
* **A boss's music without standing still:** the game waits for a set of drums only after a change of scene (`SONGA`), when the picture is black; in the middle of a scene it goes on, the old stream is ended ($91, the chip takes data fast) and two portions of the set go in every
  picture: 1.5 s until the music in Ys I, 2.2 s at most in Ys II (the console's drive 1.7 s). Before, the picture stood still for a second (also in the test ROMs FAC5F908 and 28596352).


## Songs 10 and 11 of Ys II drifted (found and mended 2027-01-01)
* AA5054B4: the drums of 10 and 11 ran ahead of the music by 1.05 ms every second and never came back (65 ms after a minute). `build_drums2.py` worked the clocks out for the pitch 964 (16384 / 17 rounded); the player's table has 963 (rounded down). All other
  dividers round the same way. Only 13, 16 and 17 had been measured over a minute. The pitches are now read from `src/sound.spc`, the correction is a signed word (`Round` in `src/extra.spc`: 1 and 104/256 blocks a round). The music itself is untouched; Ys I and the builds without drums
  are byte for byte as before. New build of Ys II: 86607A4B.
* `test/drum_drift.py PIECE WAV ...` notices it (10 and 11 on the old build WRONG, 15 right). On the new build all 11 songs of Ys II and the 6 of Ys I: 0.0 ms a second, -2 to +2 ms beside the music; song 12 is given as +10, but its strokes one by one lie where the CD's are (bass drum, snare,
  hi-hats within 0.3 ms): the CD has other instruments in that band there.
* Against the CD (`tools/drums/cmpcd.py`, which now lays the whole recording over the track at once: short pieces of music that repeats fit in several places), 6 to 9 kHz without and with the drums: 9 -38.9 and -5.4 dB, 10 -39.5 and 0, 12 -42.2 and -5.6, 14 -41.8 and -2.6, 15 -40.2 and -2.9,
  16 -49.2 and -8.8, 20 -37.4 and -3.5 (20 by the old way of laying it over). Below 4 kHz both are within 1.7 dB of the CD but for 20.

## The drums as one file (2026-12-31)
* `tools/drumpack.py pack 1|2 FILE.drums`: what a build needs of `~/ys/drums` or `~/ys/drums2` (sounds, strokes, the packed recordings without their drums) in one file, 2.7 MB for Ys I and 3.2 MB for Ys II. Put into `~/ys` as `Ys Book I.drums` / `Ys Book II.drums`, `tools/build.sh` and
  `tools/build2.sh` unpack it by themselves if the material is missing; the separation (Demucs) and everything after it is not needed then. `unpack` never replaces other drums that are there.
* A pack is made from the disc's own music: private like the ROM, kept with it in Laniker, never in the repository. Whoever builds from the public source without a pack gets the songs as recordings, or makes the drums from the own disc with `tools/drums`.
* `test/drumpack_check.sh [BUILD]` (4 s): unpacked files byte for byte, damaged packs refused, Ys I's drums built from the pack alone as in BUILD. A whole build of both games from the public source with nothing but the packs gives the released 3BCC3118 and 1546CCB3 byte for byte (2027-01-01, 06:05).

## Hi-hats that came and went (2027-01-01; the maintainer: songs 12 and 16 have a "weird" hi-hat sometimes)
* `treble.py` finds sounds that return exactly, five hi-hats at most. Song 12 has more kinds than that, song 16 soft ones between the snares: in 12 219 of 342 strokes of the separated drums (8 to 13 kHz) were not played, in 16 31 of 273. And some sounds were none: in 12 a "hi-hat" between the
  beats (86 of its 87 strokes are not in the separated drums) and a "snare" whose treble was loudest after 176 ms.
* `soft.py`, after `instem.py`: throws out strokes the separated drums do not have and trebles that swell up late, gives every stroke that nobody plays the nearest sound (the known hi-hats, and two to four cut from the separated drums as they are), and sets each as loud as it is there.
* Missing strokes before and after: 8: 22 and 0 of 209; 9: 12 and 3 of 119; 11: 2 and 0 of 97; 12: 219 and 10 of 342; 13: 8 and 0 of 124; 14: 71 and 2 of 238; 15: 119 and 17 of 311; 16: 31 and 0 of 273; 17: 12 and 5 of 208; 19: 141 and 1 of 264; 20: 158 and 5 of 671. The maintainer heard 12, 16, 19 and 20: "Better".
  Not used: 7 and 10 (no gain), 4 (loses treble), 3 and 5 (approved as they are).
* In the builds 3BCC3118 and 1546CCB3: all 17 songs in step; every sound of all areas of Ys II but for three pictures of effect 19 in 44 and 4C (a fast falling tone, 4 to 5 % off for 1/60 s; the same on the builds before); eight stretches with these songs as played, 62 pictures clean.
* `finish.sh`: how strong the drums are against the recording is now taken from their part below 3 kHz (0.84 to 0.92, song 17 1.13). By the whole it came out between 0.5 and 1.05, because a hi-hat that is only like the CD's counts for nothing when waves are compared.
* "+10 ms beside the music" for song 12 (see the section on the drift) was the false hi-hat after all, not another instrument: it is 0 now.

## One command: `tools/drums/make_drums.sh`
After `build_all.sh` (it takes the songs from the disc): `YS_PY=~/drumpy/bin/python tools/drums/make_drums.sh` makes the drums of all 17 songs, then `tools/build.sh code` and `tools/build2.sh code` put them into the ROMs. Single songs: `make_drums.sh 1:17 2:13` (book:song).
For each song: `excerpt.py` (beginning and loop), `separate.py` (Demucs: the drums alone), `join.py`, `kinds.py`, `drums2.py`, `hatlook.py`, `hatsame.py`, `treble.py`, `loo.py`, `instem.py`, `soft.py` (which sounds there are, where they are played, which are no drums), `drumplay.py` (the sound chip plays them),
`finish.sh` (the recording without them, its stream, its level). It goes on where it was stopped and never touches finished drums.
