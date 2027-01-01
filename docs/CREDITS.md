# Credits and licences

## The game
*Ys I & II* (PC-Engine CD, 1989) - program, maps, art, texts, music and voices - belongs to its owners. The ROM is made on the user's
own computer from the user's own disc: **the game logic in it is the original's program, translated by machine**, not written by us.
No game data and no generated code is in the repository. What the build makes (`release`, and everything in `~/ys`) does contain
it and is not for passing on.

## Work by others
| What | By | Licence | Used for |
|---|---|---|---|
| [PCERecomp](https://github.com/Fabiano-Gelain/PCERecomp) | Fabiano Gelain | MIT | analysis of the original program: our `port/translate.py`, `tools/ysscenes.py` and others import its instruction table; `port/ys_loop.c` is built together with its PC-Engine emulation |
| [YsRecomp](https://github.com/Fabiano-Gelain/YsRecomp) | Fabiano Gelain | MIT | its recorded play sessions of the original are our reference in the tests; first knowledge of the program's structure |
| PVSnesLib (and the WLA DX assembler that comes with it) | their authors | their own (`pvsneslib_license.txt`, WLA DX) | assembler and linker; no library code is in the ROM |
| Mesen 2 | its authors | GPL-3.0 | emulator that runs the tests; its emulation of the sound chip plays the drums while `tools/drums` makes them; not part of the ROM |
| [Demucs](https://github.com/adefossez/demucs) and its model `htdemucs` | Alexandre Défossez and others | MIT (the program) | takes the drums out of the CD's songs (`tools/drums/separate.py`); run as a tool on the builder's own recordings, neither is part of this project or of the ROM |

They are installed separately, are not part of this folder, and keep their licences and notices. Whoever passes on parts of them has to
pass on their licence as well.

## What this project adds
The SNES programs in `src`, the translator, converters, tests and scripts in `port`, `tools` and `test` and the documents were built with Claude, from Anthropic, under the
maintainer's supervision. This part, and only this part, is under the MIT licence (`LICENSE`). That does not touch the licences above or the rights to the game.
