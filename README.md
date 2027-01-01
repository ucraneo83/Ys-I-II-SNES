# Ys I & II for the SNES

A port of *Ys Book I & II* (PC-Engine CD / TurboGrafx-CD, 1989) to the Super Nintendo, a console this version never came out on.

**There is no ROM and no game data here.** You make the ROMs on your own computer from your own disc: the original's program is translated
to the SNES's processor while building, its maps, pictures, music and cutscenes are converted, and SNES code written for this project replaces everything
that touched the PC-Engine's hardware. The finished ROMs contain the game, which belongs to its owners: please do not pass them on or ask for them.

## AI disclosure

What this project adds was written with Claude, an AI model from Anthropic, under the maintainer's supervision.

## State
Both games are complete, from the opening to the ending, as two ROMs of 8 MB: `Ys Book I.sfc` and `Ys Book II.sfc`. All towns, fields, houses, shops, menus,
saved games, enemies, bosses, magic, cutscenes, the title screen, the sound effects, and the CD's music and speech, compressed inside the cartridge.

A scripted player went through both games with nothing but the buttons. It had help, so nobody should read more into it: its life was kept full, its
experience was raised, it got gold for the first shops and more life for the last fight of Book I, and in one side test a sword was put into its bag. Nobody has played either game through without such help yet. It opened every chest of both games, owned every item that the shops sell and went through the optional gifts and trades.

Good to know:
* You see 256 of the original's 288 dots in width, at the original size. The rest of the screen is a larger status area.
* The CD's music is mono and compressed, in Book II more tightly than in Book I.
* The drums of the looped songs can be played by the sound chip itself, which brings back much of the treble that the compression loses. What that needs (the drum sounds and every stroke) is taken out of the CD's recordings, so it is not in this repository; the build leaves the drums out and says so.
  One command makes them from your own disc: `tools/drums/make_drums.sh`, see [docs/BUILD.md](docs/BUILD.md). `tools/drumpack.py` puts the finished drums of a game into one file for your own further builds; like the ROM it contains the game's music and is not for passing on.
* The busiest scenes run slower than full speed, most of all the top of the belfry in Book II: about 50 steps a second instead of 60. The bosses run at 53 to 60.
* Spoken scenes that have no text in the original have none here either.
* Fights, prices and experience are the original's.

What is different from the console, besides the screen: the game also saves by itself when you enter a new place, no loading from CD, the status area always shows place, level, strength,
defence and the item in your hand, L and R change the item and the magic without the menu, and the title menu has a line NPC STEPS (ORIGINAL or CALM) that slows the leg movement of people in the towns.

## Playing
The cartridge is an 8 MB ExLoROM. It runs in Snes9x, also in RetroArch. Emulators that do not know this kind of cartridge will not run it; it has not been tried on a real console.

| Button | |
|---|---|
| D-pad | walk; fight by running into enemies |
| A | talk; in Book II also magic |
| B | use the item in your hand |
| X or SELECT | menus: gear, items, status, saving |
| L | Book I: previous item; Book II: next magic |
| R | next item |
| START | skips a cutscene |

## Optional: the CD's own sound (MSU-1)
Everything the ROMs have as compressed sound - music, speech, the sound of the cutscenes - can also play from files with the CD's own recordings in stereo. The ROMs need none of them: without the files, or for a piece whose file is missing, the sound comes from the cartridge.
After the build, from your own disc: `python3 tools/msu_pack.py ~/ys/msu "release/Ys Book I" "Ys Book I"` (227 MB) and `YS_BOOK=2 python3 tools/msu_pack.py ~/ys/msu "release/Ys Book II" "Ys Book II"` (393 MB). The files (`Ys Book I.msu`, `Ys Book I-3.pcm`, ...) all belong
in one folder with the ROM, which has to have the same name and must not be zipped. Snes9x plays them, also in RetroArch. Like the ROMs they contain the game's music: they are not for passing on.

## Building
On Linux (or WSL on Windows), with your own disc image: `./build_all.sh "Ys Book I & II.chd"`. What has to be installed and what happens: [docs/BUILD.md](docs/BUILD.md). There is no patch file: neither game ever came out for the SNES, so there is no ROM that a patch could be applied to.

`build_all.sh` prints the CRC32 of both ROMs at the end. These are the ones made here with the disc named in docs/BUILD.md. On another kind of processor yours can differ: the music is packed with fast arithmetic that rounds differently there.

| Build | `Ys Book I.sfc` | `Ys Book II.sfc` | |
|---|---|---|---|
| 2027-01-01 | 89C24257 | 1FA01FE5 | without the optional drums. With the optional MSU-1 files both games crashed as soon as the first song began (since 2026-12-31): repaired |
| 2026-12-31 | BED39C92 | 75DFF4B2 | without the optional drums. Both: bosses run faster (the last fight of Book I from 44 to about 53 steps a second, the last boss of Book II from 38 to 60); another area's music begins at once and from its beginning, the same piece goes on; large portraits stand whole in the picture, and Feena's lips move with her voice. Book II: the ghost and the bell in the belfry are whole |
| 2026-12-30, second | AFDC497C | 513E92C5 | Book II: right colours for the statues and the door beside "Adol gets the Cleria Shield" |
| 2026-12-30 | AFDC497C | 826AA656 | L and R change the item (Book II: also the magic); Book II is faster where rooms are still dark, and the people in its last scene and beside the open equipment window have the right colours |
| 2026-12-29 | 75FB74F3 | 335B6C75 | two freezes gone: when the equipment is closed (both), with the Life Drop (Book II) |
| 2026-12-28 | 91E522A2 | FF2C97A1 | first public version |

## How it works
[docs/PORT.md](docs/PORT.md) (the translated logic, drawing, sound, tests), [docs/YS2.md](docs/YS2.md) (what is different in Book II), [docs/FORMATS.md](docs/FORMATS.md) (the original's data).

`src` SNES program, `port` translator, its lists of replacements, tests against the original, the scripted player and its routes, `tools` converters and build, `test` further tests.

## Credits and licence
What this project adds was built with Claude, from Anthropic, under the maintainer's supervision, and is under the [MIT licence](LICENSE).
It could not exist without Fabiano Gelain's [PCERecomp](https://github.com/Fabiano-Gelain/PCERecomp) and [YsRecomp](https://github.com/Fabiano-Gelain/YsRecomp) (MIT), and uses
PVSnesLib with WLA DX, and Mesen. Who made what: [docs/CREDITS.md](docs/CREDITS.md). The licence does not cover the game: *Ys* belongs to its owners, and this project has no connection with them.
