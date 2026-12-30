# Ys Book II: what is different

Book II is one program on the disc, `$30`, on the same engine as Book I's `$08`: variables, call table, windows, tasks and the format of the scenes are the same, the routines lie 0 to 98 bytes further on.
`tools/build2.sh [code]` builds it into `~/ys/ii/build`. Everything that differs is in `book.inc` (BOOK, SCNUM, SCSTART, ICONTAB), in `YS_BOOK` for the converters and in `port/hooks2.txt`.

* `port/map_hooks.py` finds the counterpart of a place of Book I by the instructions around it; `port/make_hooks2.py` wrote most of `port/hooks2.txt` that way. `port/pair.py` shows both programs side by side, `port/dis_pce.py` a part of any program or area.
* Scene table in program `$30` at file offset $5783: 56 scenes. 0-35 are maps to play on, 36-41 repeat the village, 42-47 more maps, 48-55 houses and picture scenes. The reader of Book I reads maps, tiles, colours and exits unchanged.
* M.P. is in $2C44, its maximum in $2C49.

## Unseen rooms
Entry $7F15 of ten areas. Map mode ($4E) bit 2: the routine is on; bit 6: a row or column that scrolls in is dark at first. The original copies the map window (38 x 16 cells) and fills from Adol's cell over its four neighbours; walls and the
edge of the window stop it (each area has its own wall number: mine $7E, belfry $9E, files $48 $4A $FD, else $FE). Cells that were not reached show the map word in $61/$62. `src/unseen.asm` does it as a mask that is filled anew after every cell of
the camera; only cells that change are drawn. People in rooms he cannot see are hidden.

## Water canal and belfry
* The canal (area $48, scene 27) changes tiles of the map while it runs: 8 pictures of the water being let out, the waterfall in two (`WaterTiles`, `WaterShow` in `src/unseen.asm`).
* Belfry (area $46, scene 30): behind the landscape, layers of clouds move at three speeds, 40 cells round. Cells of the map with the colour sets 3-6 are replaced by a picture of 40 x 24 map words, one of three by the story. `SkyDrift` draws a row only if it has changed.

## Sound effects
48 sounds, 27 of them Book I's step for step. Together they are more than the sound chip holds, so every area has its own set: `tools/snd_sets.py` makes 14 (8 to 44 KB) and `sndarea.inc`. `SoundArea` asks for another set; `NewData` in
`src/sound.spc` takes the data while the streamed voice plays on. The belfry's bell is a sample from the disc.

## Music and speech of the CD
Twice as much as in Book I, so nearly all of it lies in 5 bytes a block instead of 9 (`tools/vqstream.c`; in Book I only speech and cutscenes): range and filter, then the numbers of four groups of four steps from a book of 256. A piece has four books, and
the two free bits of a block's first byte say which one it uses. `src/sound.spc` takes the books with the first 14 chunks of a piece and unpacks 30 blocks per chunk. The noise is pushed upwards, where the chip's own filter swallows most of it.
Track 17, the bosses' music, is the exception: short and full of cymbals, it lies there in whole blocks (bit 7 of its divider says so; the store then holds 104 chunks of 17 blocks instead of 59 of 30). The eighth voice plays the stream as well, half as loud, for headroom.

How many values a second a piece gets was calculated: each one what it had to have, then the room that was left went where most of the CD can be heard again for it. Music has 7,529 to 8,533, track 17 has 10,667, cutscenes and speech 4,741 to 5,333.

## Cutscenes
`port/film2.sh`: `two0` the opening (naming Book II), `two1` Lilia (program $24, before the game), `two2` the ending ($2C), `two3` the names of its makers ($55). The last two are recorded with `YS_LOADS`: the recorder asks the disc for another program.
`test/every_picture.py` draws every picture from the data alone, with the SNES's own limit for sprites, and compares it with the recording.

What the console does, and the converter had to learn:
* background and sprites both off at the start of a picture: the whole picture is black while the program loads;
* outside the picture the border colour (256) shows;
* more than 16 sprites on a line: the rest is cut, line by line. The SNES leaves out the first ones instead of the last, so sprites with empty lines go to the front of the list.

## People's steps
`CalmStep` in `src/options.asm`: people are the figures of class 4 whose task has no hit points ($28E6) and a speed ($28B6) of 1 to $20. Pictures from $70 on are gestures and stay as they are.

## The scripted player
`bash port/play2.sh NAME ROUTE [new|ii_EARLIER]` plays `port/routes/ii_p1.txt` to `ii_p46.txt`, one after the other. Help, said in its log: life is kept full (`YS_AID=1`), experience is raised once per stretch (`port/exp.lua`). Nothing of the story is set by hand.
The game saves by itself only when the scene or a staircase changes, so a stretch has to end with one. `port/ways2.py` finds the way from cell to cell over stairs and scenes; `port/pokes.sh` lets the original play a recorded session with story flags changed.
# Chests, shops and gifts of both games (2026-12-29)
* **Chests:** Ys I 29 of 29, Ys II 25 of 25 (one, scene 20 at 42,7, is empty in the original: "Someone has opened the box."). Proof: the item's flag before and after (item N = bit $80 >> (N & 7) of $2ABF + (N >> 3)). The last ones of Ys II: `port/routes/ii_c*.txt`; three of them stand behind doors that Lilia's key (22) opens. Ys I's four places without an item (13, 17, 21, 39) are open from the start.
* **What an older list took for chests** are doors to bosses (scenes 15, 26, 44), the way to Dalles (28) and Dalles himself (20).
* **Shops:** every article owned once, nearly all bought there with test gold (Ys I's Mirror, Silver Shield, Silver Armor and medicine came from chests): Guido (92,17), Jade (111,17), Zalem (Ramia, 101,29): `ii_g1` to `ii_g5`; Rosetty (96,55), Dios (112,55), Pim (19,21): `s2`, `s3`. Money, "not enough gold", "you already have it", "sold out".
* **Used:** Herb and Wing (`ii_g6`: the button has to be held for three steps, then the game asks), Life Drop (`ii_g5`: it has to be in his hand).
* **Gifts and trades:** Power Ring from the elder of Zepik for the Silver Bell, Golden Vase (scene 1 at 105,65) to Pim, Sapphire Ring to Donnis in the bar (`s3`); Cleria Armor from Hadat for whoever has the Cleria Sword (`ii_g7`, the sword put into the bag by the test).
* Ys I's Armor Ring has a name and an effect, but no chest, shop or event in the disc's data gives it.
* **Found by it:** `80:4B13` waits for the next picture in the middle of the logic, by a counter that the interrupt raises. Ours is raised between two passes of the logic, so the wait never ended: always with the Life Drop, and once in 256 times when the equipment closes (82:61A8, both games). Now `WaitPic` (src/ys.asm) makes a picture there. `test/run_wait.sh 1|2` forces the case. No other loop of the logic waits like that.
# The test round after the two freezes (2026-12-29, ROMs 75FB74F3 and 335B6C75)
* **Ys I:** 37 recorded stretches against the original: the result is byte for byte that of the round before; cutscenes 311 of 311 pictures equal; title; 42 sounds and all pieces of the CD; saved games; status area 30 rounds; all 57 scenes; story rooms; 23 of 23 faulty ROMs noticed.
* **Ys II:** logic of 26 stretches (three more are recorded, but ii_s56 cannot be compared, ii_h53 stops early and ii_s12 is three steps long) and pictures as before; cutscenes 230 of 230, names 239 of 239 lines; 15 sets of sounds, 11 pieces of the CD; title; calm steps; all 48 scenes; 28 saved games; 3 of 4 faulty ROMs noticed (the fourth takes out a safeguard that no scene needs).
* **In the Snes9x core:** ten saved games (saved, switched off, gone on with; damaged files are refused), the CD's sound from the cartridge and from the optional files.
* **Playthrough of Ys II:** 46 of 46 stretches from NEW GAME to the ending, `ii_p1` to `ii_p46` in one chain, no crash. Aids as before: life kept full, experience raised once per stretch.
* **Speed** (share of the time at 57 or more steps a second; full speed is 60): stretch 2 94 %, 5 75 %, 12 71 % (5 % under 30), 16 40 %, 19 68 %, 26 76 %, 32 37 %, 35 12 % (belfry: 57 % of the time 45 to 56, 30 % 30 to 44). Nowhere clearly worse than in the round before, but the belfry is noticeably slower than full speed.
# L and R, and faster dark rooms (2026-12-29)
* **`Quick` (src/options.asm):** the original asks in one place only whether the menu is wanted (82:7649 in Ys I, 82:768E in Ys II), when he stands free. L and R go in there. Same rules as the inventory: places 0 to 29 (Ys I) or 0 to 39 (Ys II) of its table, flag at `$2ABF`, then `$2C76` = place, `$2C75` = thing, `$221F` = 2. Magic: `$2C74`, then 81:74C3 and 82:6F8B as when the equipment closes. A press counts for 20 pictures, since he may be between two cells. In the tests (mark `$A5` at `$7FFFF4`) L and R go to other scenes instead.
* **Test:** `test/run_quick.sh BOOK BUILD START`: real buttons in a saved game against the inventory's table; nothing may happen while a window is open. A build without `Quick` fails.
* **Dark rooms (`UFlood`, `URowFast` in src/unseen.asm):** the flood reads the map only where it gets to, instead of copying 608 cells first; the comparison with the picture takes eight cells at once where all are shown or all are dark. `test/unseen_same.py OLD NEW` gives two builds the same random maps, without an emulator: same cells, same queue, same picture bits.
* **Found while testing:** the original's camera stands up to two cells outside the map at its edges. The first version of `UFlood` took that wrongly (the Ys Core was dark but for one row), and the first version of the test never went there.
* **Speed** over the same part of the way, steps a second on average: belfry 47.4 -> 49.9 (lowest 32 -> 40), stretch 5 55.6 -> 57.3 (lowest 40 -> 47). What is left in the belfry is the drifting sky, the figures and the map together.

# Colour sets of the figures (2026-12-29)
* The PC-Engine has 16 colour sets for sprites, the SNES 8. `GetSet` (src/ys.asm) gives each of the original's sets one of ours when a figure needs it. When none was free it overwrote the last one, whose owner then had wrong colours: in the last scene of Book II one man was white and a woman blue. Now the set that nobody has needed for the longest time goes, never one of the picture being made (`SETUSE`); `SETMISS` counts when that is not enough, and the scripted player reports it.
* **The last scene (34) needs ten in one picture:** eight people, Adol, and a black set for the pieces that hide two heads behind the text window. Two people share a set twice: 2 goes into 1 (14 colours together), 0 into 6 (15). `JoinTiles` renumbers their pictures once, in RAM; no colour changes.
* Found by looking at the pictures of the playthrough, not by a test that compares numbers: no recorded session of the original shows this scene.

# Played through on the build with L and R (2026-12-30, AFDC497C and B09D4458)
* **Ys Book I:** 39 of 39 stretches (`port/play1.sh`, routes a2 to p4) in one chain from NEW GAME to the ending, each from the saved game of the one before. **Ys Book II:** 46 of 46 (`ii_p1` to `ii_p46`), into the ending film. No fault in either game. Every picture taken on the way was looked at.
* Aids: life kept full, experience raised once per stretch, gold for the first shops of Ys I, more life for the last fight of Ys I (eight fireballs of 20 can hit in one picture, and this player does not step aside). Films are skipped in these runs; they have tests of their own.
* What stopped on the way was the player, not the game: the item button has to be held for three of the game's steps (the mirror in the ice); Tarf does not hear him from the right, in older builds either; route k1 tried a door that does not lead on.
* **Speed of Book II** (share of the time at 57 or more steps a second; full speed is 60): stretch 2 94 %, 5 77 %, 12 70 % (5 % under 30), 16 45 % (the rest 45 to 56), 19 70 %, 26 79 %, 32 52 % (44 % at 45 to 56), 35 17 % (belfry: 70 % of the time 45 to 56, 12 % 30 to 44).
* **People beside the open equipment window (2026-12-30):** a menu's icons take four of the eight colour sets, its cursor one, the black pieces that hide people behind a window one more; two were left for everybody else, and also people whom nobody can see took one. In scene 18 somebody beside the window had a white face and a blue coat turned light. Found by the comparison with the original, dot by dot (89 of 141 pictures equal; 107 in the release before; now 129, the others a cursor or a window one picture earlier or later). Now the black pieces share the cursor's set (it uses neither colour 1 nor 15, `SpriteSet`), and what is off the picture or wholly below the windows only gets a set that nobody needs (`SetFor`, `PartSeen`). The other 25 stretches are the same to the picture. Test: `test/run_crowd.sh`, and two faulty ROMs in `port/broken2.sh`. Book I has two sets for icons and is not changed.
* **Music while an area's sounds are loaded:** the slowest set takes 2.5 s (149 pictures, on the title screen). The packed pieces have 3.3 to 3.8 s in store, piece 17 (whole blocks) 2.65 s: a long test that changed sets while 17 played had 0.14 s of silence once. The game never does that: 17 is the bosses' music, in scenes 42, 43, 45, 46 and 47, whose sets are those of the areas around them. The test now changes sets under pieces 9, 13 and 14, which do play on from one area to the next, and lets 17 run without.
* **Two parts of that change, each with a faulty ROM:** `hidden` (hidden people take sets again: 92 of 141 pictures) and `crowd` (the black covers take a set of their own: 113 of 141). Scene 18 alone does not need the second part: the first version of `crowd` was as good as the healthy one (129), so both `tight` (healthy, has to be right) and `crowd` lose one more set while the icons are there.
* **The round on these builds, Ys I:** 37 recorded stretches byte for byte as in the round before, cutscenes 311 of 311 pictures, 23 of 23 faulty ROMs noticed. In `last1` and `last` (the last fight) most pictures differ by about 50 dots: the twinkling sky is redrawn four rows a pass, and that strip appears 1/60 to 1/30 s later than on the console; floor, figures and fireballs are equal in every dot.
* **Ys II:** 28 comparable stretches of the logic as before; cutscenes 230 of 230 pictures, names 239 of 239 lines; 15 sets of sounds, 11 pieces of the CD, the bell; 48 scenes; all faulty ROMs noticed. **Both:** saved games, the optional soundtrack.
* **Which build was played:** Book II's 46 stretches were played on B09D4458. What is released differs from it in this one thing only, which works while a menu with icons is open.
