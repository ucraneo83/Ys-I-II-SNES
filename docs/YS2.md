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
* **Ys II:** logic of 29 stretches and pictures as before; cutscenes 230 of 230, names 239 of 239 lines; 15 sets of sounds, 11 pieces of the CD; title; calm steps; all 48 scenes; 28 saved games; 3 of 4 faulty ROMs noticed (the fourth takes out a safeguard that no scene needs).
* **In the Snes9x core:** ten saved games (saved, switched off, gone on with; damaged files are refused), the CD's sound from the cartridge and from the optional files.
* **Playthrough of Ys II:** 46 of 46 stretches from NEW GAME to the ending, `ii_p1` to `ii_p46` in one chain, no crash. Aids as before: life kept full, experience raised once per stretch.
* **Speed** (share of the time at 57 or more steps a second; full speed is 60): stretch 2 94 %, 5 75 %, 12 71 % (5 % under 30), 16 40 %, 19 68 %, 26 76 %, 32 37 %, 35 12 % (belfry: 57 % of the time 45 to 56, 30 % 30 to 44). Nowhere clearly worse than in the round before, but the belfry is noticeably slower than full speed.
