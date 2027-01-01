# The original's logic on the SNES

Since milestone 5 the game logic is not rewritten: `port/translate.py` turns the PC-Engine program (HuC6280) into 65816 code
at build time, from the user's disc. What touches the PC-Engine's hardware or BIOS is replaced by routines in `src/native.asm`;
the list of replacements is `port/hooks.txt`. The generated code is the game's: it stays in `~/ys/build`, never in this folder.

## Why it works
* About 90 % of the instructions exist on the 65816; the rest (bit branches, swaps, register clears) become 2-6 instructions.
* Measured over 8,140 passes: 24,974 instructions per frame, of which 18,369 wait for the picture and 2,700 build the sprite list.
  The game logic itself is under 2,000 instructions per frame.
* Data access is regular (measured with `port/ys_access.c`): page 2 is always bank $80; page 3 code reads only its own tables;
  everything else goes through one helper that maps linear pointers to banks $83-$86.

## Memory
| SNES | what |
|---|---|
| $7E:0000-01FF | the original's zero page and stack (its $2000-$21FF); the 65816 stack is the same page |
| $7E:0200-1FFF | ours: queues, sprite list, map rows; $0500-$05FF for `native.asm`; direct page of `ys.asm` at $1F00 |
| $7E:2200-3FFF | the original's RAM at its own addresses |
| $7E:4000-7FFF | program banks $80 and $81: tables and variables (code runs from ROM) |
| $7E:8000-FFFF | banks $83-$86 flat: the area's data; page 3 of the area's code bank is read at $E000 |
| $7F:0000-1FFF | map window while a scene loads, then map rows that a door has changed (28 more at $7F:A400) |
| $7F:6A00, 6C00 | cells on their way to the map; what each half mask holds (MASKST) |
| $7F:8000-A3FF | masks; $A000 where the pictures lie in the ROM; $A200 our colours |
| $7F:C000-FFFF | copies of a beaten boss's pictures while he dissolves |

ROM banks: from $81 on maps and tiles (`tools/conv_ys1.py`; every map has a list with the address of each row, and rows that are alike lie there only once); $A1 = common code (resident + bank $80) + bank $81, $A2 = common + bank $82,
$A3 = common + the start of the program (bank $83), $A6 and $AE = common + areas (bank $86); $A5 our own routines; from $C0 on the areas'
32 KB images and all sprite pictures (`port/conv_logic.py`).
The common code lies at the same place in each, so a return works from everywhere, as with the original's page 2.
The low three bits of a ROM bank are those of the original's bank: a task's bank number is its ROM bank (table PBMAP).

## Special cases in the translator
* far calls (`JSR $4B63/4B69/4B6F`, skip, address) become `JSL`; calls with inline parameters are resolved at build time;
* tasks: resume addresses are ours by themselves (they come from the stack); a new task's address is looked up (`FindTask`);
* operands that the program modifies are read from the bank's copy in RAM;
* tables of bank $82 stay in ROM (long addresses).

## Drawing
* Map: ours (`ys.asm`), scrolled by the original's camera; the field shows the middle 256 of the original's 288 dots.
* Sprites: `Sprites` reads the original's actor list and piece tables and makes 16x16 sprites; `GetCell` keeps 128 of the original's 512
  cells in the video memory and brings up to 20 new ones per frame from the ROM (or a cover mask from RAM).
  A cell without a single dot is found out when it is fetched first and gets neither a place nor a sprite.
* Cover masks: the original's rules, in one routine per pair of cells (`MaskPair`; with a window open the original's own code). `MaskRow` writes them to RAM,
  but not again if that half is already all covered or all open (MASKST). They are sprites behind the map with the highest rank.
* Colours: the original's palette memory ($3C00) is converted when it asks for a transfer; fades use a table (`FadeStep`). Colour 0 lies behind the status area
  too, so the field has its own (HDMA 4, table BACK): lightning turns it white.
* Code of `ys.asm` that is called from other banks needs `+$800000` (fast ROM); without it the light took 127 lines of a frame instead of 48, and the profile
  (`run_hot.sh`, banks $80 up) did not show it.

## Sound (milestone 10)
* The original's effects and part of its music are small programs for the console's sound driver (six channels, waves of 32 steps, noise on two). A number means the
  same sound in every area, there are 42: 8 pieces of music (02 05 06 07 08 0B 10 11) and 34 effects (12 and up). `5CDE` with a number below $30 plays a track of the CD
  instead: those are silent until there is music from outside.
* `port/run_snd_all.sh` plays each number once in PCERecomp, alone with the driver (`ys_snd.c`: the game stops at its main loop, the area's data are put in), and logs the
  channels at every step (60.3 a second) until the sound ends or the driver is in the same state again: exact loops. `port/snd_conv.py` makes tracks of it: levels,
  pitches, waits, and "play those bytes again" (71 KB become 36). The 15 waves become looped samples of 1, 2 or 4 samples per step, the lowest pitch decides.
* `src/sound.spc` (the sound chip, 0.9 KB): 12 tracks, 6 of music, 6 of effects; an effect owns its voice as long as it runs. `src/sound.asm`: the program goes to the chip
  at the start, the 38 KB of data in the moments when the main processor waits for the next picture (done after 1.6 s); then one number per picture, from a queue of 8.
* Not the same as the original: noise has one pitch for all voices (nearest of the chip's 32), the chip rounds waves a little (filter), one step in 300 is longer.
* `test/run_sound.sh`: every sound at the title menu, the chip's registers in every picture against the log. `YS_SOUNDS=1` lets the scripted player note what the game asks for.

## Music and speech of the disc (MSU-1, milestone 11)
* `tools/build_msu.py IMAGE.chd DATA.bin OUT_DIR [TRACK ...]` makes `ys-snes.msu` (empty) and `ys-snes-N.pcm` from the user's own disc image: N = track of the disc (3-43);
  96, 100, 104 = the three streamed speeches of Ys I (ADPCM of the disc's files $60, $64, $68). The image's audio blocks are decoded by `tools/cdfl.c`; each is checked
  against the image's own CRC-16. A track repeats as a whole, as on the console.
* The logic's calls are the original's (`Song`, `SongRepeat`, `SongTrack`, `SongPause`, `SongResume`, `SongFade`, `VoicePlay` in `src/native.asm`); `MsuTick` in every vertical
  blank starts a track as soon as its file is there and moves the volume: fades of 2.5 or 6 seconds. Without an MSU-1, or without a file, it is silent and nothing waits.
* **Music at a change of scene (2026-12-31).** The original: a new area ($7D11) ends the music, clears its note of the last piece ($319B) and reads the disc, so there is silence and every piece begins again; between
  scenes of one area (field and Zeptik) the old piece fades for 2.5 seconds and goes on from there on the way back. The maintainer's rule here, everywhere: the same piece simply goes on; for another one the old one is
  silent at once and the new one begins from its beginning. `SongScene` ($7CA5, Ys II $7F04: every change of scene) sets `SONGW`; the first `Song` after it decides; if none comes within 45 passes, `SongWait` ends the music
  after a change of area and leaves it alone within one. In Ys II the area's sounds wait for that decision and for the old piece's end ($94), or it went on for a second while they were loaded.
  `test/run_music.sh [BUILD ROUTE FROM]` (`POKE=PICTURE` for the case "the same piece"), `port/play_music.lua` for whole playthroughs. (Twice found by the maintainer: first the missing step at a change of area, then the scenes within one. The whole of Ys I with it: 203 of 204 changes right, the last is the return to the title.)
* Loudness: the disc at 224 of 255 (`MSUFULL`), a voice of the chip at 25 of 127 (`M` in `snd_conv.py`): one voice at full level is 22 % of the disc's full level, as on the
  console (measured balance in PCERecomp's `mix.h`, from Mednafen).
* Cutscenes: `test/run_film_test.sh NAME FIRST STAGE` (every dot), `test/title_check.py` and `test/title_solid.py` (the title, its words letter by letter), `test/names_check.py` (the makers' names, line by line), `test/run_wide.sh`. The console's CD drive takes about 1.7 s from the command to the first sound; the pieces start that much later than the command in the recording.
* For players: `tools/msu_pack.py` makes files named after the ROM, with loops from the same places as on the cartridge and as loud. If the MSU-1 finds no file for a piece, `CARTNOW` lets the cartridge play it (`MsuTick`, `StreamTick`). `test/msu_check.py` plays both games with it in Snes9x, two files missing. `test/msu_films.py` plays every cutscene with it and every file once through the game's own code. `test/snes9x_save.py` saves, switches off and goes on in Snes9x.
* `test/run_msu.sh ROUTE:START ...`: the scripted player with the music, every command to the MSU-1 is listed.

## The CD's music without MSU-1 (milestone 12)
* `tools/build_stream.py` makes one pass of each piece out of the files of `build_msu.py`: exact loop (found to the sample, blended over a tenth of a second), mono. The music of Book I is plain BRR, 11,636 values a second, in chunks of 153 bytes (17 blocks);
  speech and cutscenes, and nearly everything in Book II, have 5 bytes a block instead of 9 (`tools/vqstream.c`, YS2.md). 5.06 MB. `tools/mkrom.py` spreads the chunks over the free banks of an 8 MB cartridge (ExLoROM, map mode $32, header in both halves).
* `src/stream.asm`: in every vertical blank the main processor tells the sound chip either to expect a chunk or that there is none. A chunk goes by HDMA 1-3 in the first 51 lines of the
  picture, three bytes and a counter per line; it costs almost no time. The chip (`Burst` in `src/sound.spc`) reads along, about 54 of the 65 cycles of a line, and reports what arrived whole;
  what did not is sent again. Its store holds three seconds.
* The chip does its own steps right after what the main processor sends. At a time of their own they met the chunks for seconds on end (both come 60 times a second).
* The chip keeps the main processor's count (`EXP`). The next number is a command; 2 to 52 further on is a chunk that began while the chip was busy (missed, sent again); anything else is an
  old chunk that HDMA repeated because a picture took too long (ignored). Before this, a repeated chunk could wipe out a command, and both processors waited for each other for ever (route n2).
  The vertical blank switches HDMA 1-3 off first thing. If there is no answer for 20 pictures all the same, the main processor takes the chip's number (`STRSYNC`, 0 in all tests).
* With an MSU-1 the files are used instead. Where the second half of the cartridge cannot be reached (the usual Mesen does not know this kind) there is silence: `STROFF`.
* Tests: `test/run_stream.sh` (every piece, loop, end, pause, fades, effects over the music), `test/run_cart.sh` (routes of the scripted player: right pieces, and heard),
  `test/run_snes9x.sh` (Snes9x core: 99 % the wave of the CD below 3 kHz). Emulator: `mesenh-exlo` (`MESEN=` another one).

## Windows, texts and houses (milestone 6)
* `src/window.asm`: the original writes windows and letters into its video map. Here those words are kept in RAM (WMAP $7F:2000, by cell from the
  camera, 0 = the scene's map shows); `WinShow` brings the changed rows to our map. Letters and frames are 256 tiles at VRAM $3000. A window is
  moved into the 32 columns we show (`WinFit`); tests keep the original's place (`nofit`).
* Houses (scenes 64-72) are not maps: portrait of 16x16 cells, people as sprites, text panel of 20 columns = 288 dots. We have 256, so 15 of the
  portrait's 16 columns are shown and the panel has 17 with **proportional** letters (`src/panel.asm`, on BG3, drawn dot by dot into PBUF
  $7F:5000). `HouseShow` maps our columns to the original's. The logic goes on counting 18 letters per line; PPOS remembers the dot where each column
  begins. Spaces are 6 dots, less in full lines; `port/widths.py` tried the rule on all 560 lines: all fit (three last letters move by 1-2 dots).
* A small window over a house ("you already have it") lies on BG1: text only goes to the panel while `$3E` = 1.
* A wide window over a portrait (a book) goes to the video memory in one picture (`HouseShow`), the people are covered in the next, as in the original. Cells that
  are wholly covered share one sprite picture (SOLID, `GetCell`); wholly open masks need none. `WinFit` moves such a window itself, so that the covers lie right.
* Large portraits beside the field (Feena, Reah, Dark Fact; 64 cells) stand at the edge of the original's 288 dots: our view glides to their side (`Camera`, PORTR, set
  by hooks) and they show when all of their pictures are there.
* Spoken texts come from the disc over the area's pictures; afterwards the original reads the file with the area's number + 1 again: `LoadFile` takes the area's list.
* A person's picture has several parts, each with its own colours, ended by 0 (`@part` in `Actor`); in the field there is only one.
* One vertical blank carries 2,560 bytes (VBYTES): what windows and text need goes off the sprite pictures of that frame. More = lost lines.
* Portraits are converted by `port/conv_logic.py` (kind 1 tiles, kind 2 map); the original's unpacker calls get the map byte by byte (`StreamByte`).
* The jump to other scenes by L and R is for tests only (for the player they change the item, YS2.md) and is refused while he could not use a door either: in a house, with a window open, during an event (bits 3, 4 of $25).

## Doors, the dark mines, bosses (milestone 8)
* Doors and walls that break (`src/map.asm`): the original changes the unpacked map in its memory and the picture. Our maps stay in the ROM behind a table with the
  address of every row, so a changed row moves to RAM (`RowRam`, up to 60) and the table points there. What was drawn over those cells is taken away (`WinMapAgain`).
* Maps that depend on the story (scenes 3, 5, 10, 27, 30, 50; mode bit 4): the original asks the area's filter ($7F1E) for every block when a scene loads. Here
  `tools/conv_ys1.py` tries every story flag at build time and puts the changed rows of blocks into the ROM; `StoryRows` only redirects the rows' addresses.
  Without it a door that had been opened was shut again when he came back (found by playing: he was walled in behind the first boss; no recorded stretch showed it).
  `port/run_storymap.sh` loads the six rooms with and without their flags and compares the whole map with the disc.
* The dark mines (scenes 6-9): the original gives cells its dark colour set 14 and lights a circle of 10 cells around him, stretched while he walks (five shapes,
  `LightRows`). Our set 5 is that set while DARK is on; a step of the light only touches the cells between the old and the new edge. Tiles below DARKT
  (area table $F102) are never dark. A dark cell covers everybody: `DarkMask` decides that once for somebody who is wholly in the dark.
* A beaten boss dissolves (`Dissolve`, `DisCell`): 8 steps, each ANDs his pictures with a mask that turns by one bit per line. His pictures are copied to RAM for it.
* The last fight (scene 53): the room fades to black except the floor (colour set 1), and four rows of 36 cells per pass become a twinkling sky. `SkyRow` does
  that in one go and only draws the stars that change (reading, changing and writing the rows one by one made half of all frames late); while SKY is on, columns
  that scroll in take the sky, not the map. Our view follows him inside the original's 288 dots and never beyond (`Camera`): there its own view stands still.
* The vertical blank: cells of the queue count as 40 bytes each and new colours as 480 in the budget of `Sprites`; without that the sky's first frames lost a colour
  set. `run_passes.sh` counts the transfers that are not done when the picture begins (none).
* Reading the picture back (`WinRead`): a cell that shows the map gives the tile with its colour set, as in the original's video memory. The last fight
  tells the floor from the starry sky by it.
* What the original writes straight into the video memory (the fire of the first boss) shows one frame earlier there than the sprites; here both come together
  (`port/late_cells.py NAME`: every dot that differs is right one pass later).
* Where the bosses are: `port/triggers.py`, `port/callers.py`. A closed door or a chest starts most of them: scene 3 (5,15), 5 (the chest at 5,8), 9, 25 (17,25), 37 (45,30), 52 (10,133), 53.

## Menus, items and saved games (milestone 7)
* The menus are the original's code (tasks at 82:60F8, 638D, 6583, 67EB, 67E7, 60AF). SELECT or X opens them, B uses the item in hand, A talks.
* Icons (`src/menu.asm`): the original draws them as 2x2 map cells with map colours 10 and 11. Ours has neither tiles nor colours left on that layer, so
  they are 16x16 sprites in front of the window (`Icons` in `ys.asm`), with two of the eight sprite colour sets while a menu is open; the menu's cursor
  is drawn before them. Their numbers are 64-127 among the original's sprite cells (letters there). The menus' blue is colour 15 of our set 7.
* Saved games: 45 bytes, packed by the original (table at 82:67B8). `SRAM` = 128 places of 64 bytes at $70:0000 with a sum and its complement; 1-95 are the
  player's, 0 is written at every scene entrance and with every save. The packing goes through pointers: $2000 on is the original's zero page, ours lies at 0
  (hooks 82:66B7, 82:670B). `port/brm.py` turns the console's backup memory into ours (tests).
* While LOAD or SAVE is open the original shows a second page of its map; ours stands still (`frozen`). The status area shows the saved game under the arrow.
* `StartMenu` (`ys.asm`): with a saved game, CONTINUE or NEW GAME; it uses the original's own way to start with a file (`$2ABA`).
* Texts that the program changes while it runs (sizes of windows, letters) are read from their copies in RAM (`CELLTAB`, `ReadText`).
* Letters of the console's own 16x16 font become the game's letters (`Glyph16`).

## Where the translation could have holes
The translator only follows code that something leads to. Three lists feed it: the areas' trigger zones, the people of a scene (their routine, parameters 8-9
and, found late, **parameters 11-12: what happens when he is spoken to**), and tables of tasks. A hole stops the game (`Trap`) only when a player gets there, so:
`port/scan_code.sh` marks every instruction of Ys I that really ran in the 40 recordings, `port/untranslated.py` lists what of it is not translated.
Result 2026-12-26: in the areas nothing but the boss's own mask clearing (A12:7352) and the sounds.
For Ys II (2027-01-01) the same scan with its own lists (`ii/build/logic.json`, `hooks2.txt`) finds only pieces written anew for the SNES; it covers the recorded half of the scenes. For all 48 scenes, recorded or not: `test/people_check.py`: 215 people and things,
30 conversations and 55 places, every routine translated (a list with one taken out is noticed). The houses (scenes 48 to 56) are not in its list; nobody has been spoken to there by it.
Picture sets that an area loads by itself must be in `data2.bin`: `port/conv_logic.py` finds them by the code that names them (two patterns); a missing one stops at PackSize.

## How to add a piece that is skipped
Remove its line from `port/hooks.txt`, run `port/run_translate.sh --report`: it lists what still touches the hardware and how the code gets
there. Read the original with `port/hudisc.py ANALYSIS SPACE:ADDR COUNT`. In a run, a missing piece stops the program and the tests
name the place (`port/where.py`, `port/stack.py`).

## Tests
* `port/run_windows.sh` records the stretches of `windows.txt`: the original's RAM at every pass of its main loop, its picture every 11 frames.
* `port/run_compare.sh [NAME...]` lets the SNES version play them from the same start with the same buttons: the whole RAM after every pass,
  and every dot of the field. A difference is written down and corrected, so later ones show too. `lock_skip.txt` lists what is not
  compared, and why. `run_lock.sh` is the same without drawing.
* Result 2026-12-25: 17 stretches (fields, Minea, shrine, all nine houses), 1010 pictures, 1007 equal; two of the others show the original while it
  prints a letter, in one a sprite comes a frame later while the screen is black. In houses the portrait is compared, the panel by eye
  (`show_panels.sh NAME:COUNT` puts ours beside the original's). In the memory only: the hidden bit of
  masks off screen (the original reads leftover cells there), scratch bytes of drawing code that is not used, and in one stretch two enemies
  43 and 45 columns from the camera (36 are visible) that step differently because the original had not unpacked the map there yet.
* The test corrects what differs, so it can hide a thing that never happens in ours: a door that stayed shut was found only by walking in. Now it says
  when a scene change did not come by itself; and always play the new thing too (`port/run_visit.sh NAME SCENE ENTRY "KEYS" "FRAMES"`).
* `port/bt.sh [NAME ...]` builds and compares, and stops if the build failed. `run_crash.sh SCENE` shows the way into a crash.
* `port/run_saves.sh`: save, switch off, CONTINUE, walk on, LOAD: every value as saved. `run_menus.sh` makes `release/menus.png`.
* Menu stretches (`load wing item save equip gear gift chest`): what differs is the font of the digits in the lists and single frames when a window opens or
  the arrow blinks. `run_broken.sh c`: icons in wrong colours, wrong cursor step, unchanged texts, saved games read from the wrong place.
* `port/run_broken.sh e`: places only the scripted player has reached (after a spoken text, Reah's portrait) and the opening of a wide window, every single picture.
* `port/run_broken.sh b`: wrong letters, one part of a picture only, masks of the map in houses, too much per vertical blank.
* `port/run_broken.sh a`: masks in front instead of behind, enemies at a wrong speed, enemies on ground reserved for the hero. The last one was
  not noticed at first: that rule stopped a walker only 34 times in 64,000 steps of the recordings; stretches `rare1`, `rare2` cover it.
* `port/run_broken.sh d`: a door that opens but is not drawn, a dent in the light, masks never written, somebody half in the light hidden, a wrong mask for the dissolving.
* **Playing it:** `port/run_play.sh NAME ROUTE new|keep|OTHER` (`play.lua`, routes in `port/routes/`) plays with nothing but the buttons: finds its way by the original's
  walking rule, reads texts, answers questions, shops, fights, uses things. `new` = a new game, another run's name = CONTINUE from its battery memory. With YS_AID=1 his
  life is kept full (the log says so); strength, gold, things and story are always earned. `scan_story.sh` + `show_story.sh` = the way real players went;
  `figures.py`, `triggers.py`, `map_part.py` = who and what is in a scene.
* Bosses no recording shows are beaten by a script: `port/run_boss.sh NAME SCENE ENTRY "WALK" "ROOM"` (`boss.lua`: runs at whatever is there, cannot be hurt).
* Speed: `port/run_passes.sh SCENE [ROM]` = lines of the screen per pass, where they go, passes longer than a frame; `run_late.sh "SCENES" [ROM]` = late frames with
  the same dice for both ROMs. One run says little: the released ROM had 21 to 137 late frames in the same scene.
* `port/run_all_scenes.sh`, `run_fight.sh`, `run_look.sh NAME "150-330 right" "200 300"` (play and take pictures), `run_hot.sh` (profile).

## Speed of bosses and portraits (2026-12-30)
Found by the maintainer on a real device; a note of 2026-12-27 ("at the first boss a third of the pictures come late") had been left open, and the playthroughs only ask whether a scene can be finished.
* **First boss, 37 -> 59 steps a second.** He reads two rows of 45 cells back from the picture in every step. `WinRead` did rows inside the 48 columns that we keep in one go and everything else cell by cell: now `@long` does those
  too, with the same words as before. `Convert` looks at each colour and converts only those that changed (`CGPREV`), instead of 14 sets in every step in which one flickers.
* **Second boss, 49 -> 56.** `Div16` uses the console's divider when the divisor fits into 8 bits. All other fights: 58 to 60 (`test/run_boss_speed.sh`).
* **Large portraits, 43 -> 60.** 64 cells went the long way through `Piece`, `OneCell` and `GetCell` in every step. Cells that are loaded and have no mask take a short way, and a portrait that has not changed stays in the
  sprite list as it is (`PKOK`: same actor, place, picture, flags, place in the list and colour sets, nothing missing); only its pictures' places are marked as used. `MaskPair` knows open windows.
* **Lips.** They are moved by the logic, 15 steps a movement, the voice runs by itself (track 29 of the disc): in a slow scene they fall behind. Original: 36 movements in 570 pictures; ours had 794, now 570 to 573
  (`test/run_feena.sh`, which looks at her mouth in the pictures as well). The original's program stands still while the drive looks for the track (6.8 s after the portrait, 13 pictures before the voice is heard), and reads the
  area again after it (about 5 s): those waits are left out.
* **Portrait and text window.** In the original they stand side by side (dots 0-127 and 128-279 of 288). With the portrait's outer edge at ours, `WinFit` had to move the window onto it, and a window's black does not cover sprites. The
  view now stands 24 dots further in: all of the window, all of the face, the outermost hair cut off. `PORTR` 3 = a portrait without a window (Ys II): all of it. Ys II has three, in areas $46, $48 and $4C (Feena at the end); until 2026-12-31 only $48 was hooked, and the end showed five sixths of her face (seen on the playthrough's pictures).

## Game over, and the dark beside an open menu (2026-12-30)
* **The box of GAME OVER** is the original's whole field. Our view stands up to 32 dots aside near the edge of a map, and the box went with it (found by the maintainer). `PORTR` 4 puts the view in the middle at once; the line in the status area is centred.
* **Things shone through the dark while a menu was open** (enemies in the mines of Ys I, people, doors and chests in rooms not yet seen in Ys II): with a window open `WinWord` said what covers a figure, and it knows neither the light nor unseen rooms.
  Now it only speaks for cells that a window covers (`MaskPair`, `MaskCells`). `test/snes9x_tour.py` counts dots that shine in the dark: 126 in scene 6 before, 0 now.
* **The round edge of the light** is figures, too, and where a window lies over it the original covers them with 20 cells of its own (A12:73B6). They were never made here, and what lay in their place tore the edge. Now `MaskEdge` keeps for each cell
  which of its quarters cover, and `GetCell` takes the picture for that from `QuadPic`. Compared by eye with the original's menu in the mine (a recorded session with SELECT added).
* **Loading beside an enemy:** when a room starts, the original places its enemies at fixed cells, also where he stands (they come back later only out of sight). A game saved on such a cell with little life ends at once; so it does on the console.
  `tools/save_edit.py` reads and changes saved games.

## Speed of the last fight of Ys I (2026-12-31)
* It had 44 steps a second (30 at the lowest) in every build so far; `test/boss_speed.py` said 60 because it took "boss life 0" during his speech for his end (corrected: his life has to be seen above 0 first).
* On average a picture has 80 lines to spare; single steps miss it by a few: 240 lines as a rule, 265 to 290 with figures behind something (`port/step.lua`: every step and its parts; `port/prof.lua` + `prof.py`: instructions by routine. The coarse `speed.lua` counts the time
  from one label to the next, waiting included: twice it pointed at the wrong routine).
* `SkyRow` works on four cells at a time. After a missed picture the stars stand still for 16 steps (`SKYHOLD`): about 30 lines. With 8 steps: 52.6 on average, 37 at the lowest, 2 of 73 seconds under 45 (before 39).
* The status area is drawn only where one of its values has changed, and all of it once in 64 steps (`StList`).

