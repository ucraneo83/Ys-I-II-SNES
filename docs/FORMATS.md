# Ys Book I & II (PC-Engine CD, USA) - data formats

Read from the game's code; checked against the running game where it says so.

## Areas
File N = data-track sector (N + 2) * 32; sizes in sectors at file 0 + $181. An area is a pair:
- **even file, 32 KB** - code and tables, CD RAM $6000 (banks $83-$86);
- **odd file, 64 KB** - packed data, loaded to the sound chip's ADPCM memory and unpacked from there.

## Packing (LZSS; $80:507B start, $80:508C next byte)
Bits from the top. `1` + 8 bits = a byte. `0` + 8-bit window position + 4-bit length = copy length + 2 bytes.
Window: 256 bytes of zeros, writing starts at $EF, positions are absolute.

## Maps ($81:6A3A-$6C2D; header read at $81:6C2E)
Header: width, height (in blocks), flags, outside tile, one byte unknown, block table (16 bits), data base (16 bits), ...
A block is 16x16 cells of 8x8 dots, one byte per cell. Table entry: `$FFxx` = filled with xx; bit 15 = stored by columns;
the rest = offset in the odd file. Unpacked blocks sit in a 128x64-cell ring ($87:C000).
Map cell = palette table[tile] * 256 + tile + base ($2C51 bank, $50 pointer, $5F/$60 base).
**Checked:** first field (files 14/15, 8x8 blocks, 253 tiles): 576 of 576 screen cells equal, at two places.

## Scenes and exits (Ys I)
Scene table in program file 8 ($82:7D24): 2 bytes per scene = area file, index. Scenes 0-56 are the playable maps; 57-63
repeat Minea (scene 0), 64-72 are picture scenes. Even file, header word 8 + index -> record: length 8, then map, tile set,
sprites, actors (16 bits each; picture scenes have length 9 and another layout).
Map header +2 = mode (bit 3: the map closes to a ring of 256 cells; bit 4: the area changes blocks by story flags; bits 0 and 6:
dark mine), +3 outside tile, +5 block table, +7 data base, +9 trigger list.
Trigger, 10 bytes: x, y (cells), width, height, routine when Adol stands there, routine on arriving there; ends at x bit 15.
The first trigger that holds his cell counts, after each step and at walls. Exits set scene ($6D) and entry ($6E = trigger
number in the new scene) if he looks the right way. Arriving: middle of that trigger, then usually 3 steps in one direction.
`tools/ysscenes.py -v` lists all.
**Checked:** 15 scene changes in the recorded playthroughs, target and arrival right (`test/run_exits.sh`); 3 more were story
events, not exits.

## Tile sets (header read at $81:6CCA; pointers are offsets in the even file)
+0 high byte of the map cell per tile; +2 flags per tile; +4 cover shape per tile (8 bytes, 1 bit per dot);
+6 colours: count, then 32 bytes per palette; +8 packed tiles: offset in the odd file (first word = size in bytes).
Colour 15 of palettes 1-7 is replaced by the game (text colours).
**Checked:** first field, 256 tiles equal to video memory byte by byte.

## Adol (entry 2 of the even file's header: four looks; +1 sword, +2 shield)
Record: tile table, colours, packed pictures, packed changes (XOR) for the look. Pictures of 16x32 = blocks n and n+2:
standing 1, 8, D, 14; step one 0, 5, C, 11; step two 4, 9, 10, 15 (down, up, right, left).

## Walking ($80:525B, $81:76F5)
Position = left edge and middle line of the picture. Steps of one cell. The place is two cells wide (that cell and the one
to its right). Flags: bits 6-7 solid for one of two layers, both = solid for all; bit 5 = only fully solid counts;
bit 3 = closed to others than Adol; bits 0-2 = cover height. If blocked, the cells to each side of the blocked place are
tried and he slides there. Buttons: down, up, right, left. FAST: 4 frames per cell.
**Checked:** 1,540 decisions in four recorded playthroughs, all right (`test/run_walk.sh`).

## Cover ($81:7A13-$7C09)
A mask as big as the character lies on the present cell and on the next one. Rows from the top need cover height 3, 2, 1,
0; the tile's cover shape is cut out of the character. **Checked:** 579 pictures of the original, all right
(`test/run_cover.sh`).

## Status area
File 9 at $103E: packed, 256 tiles = border, letters, digits, panel (the original's video memory tiles 256-511); colours in file 8
at $5CBB (background palette 15). File 15 at $DE89: packed, 80 tiles = 20 icons of 16x16: 5 swords, shields, armours, rings;
colours in file 14 at $4524. `tools/conv_ui.py`.

## On the SNES
Screen: lines 0-15 border, 16-143 field (256 of the original's 288x128 dots, 1:1), 144-159 border, 160-223 status area.
BG1 = field (palettes 0-5), BG2 = border and status area (palettes 6-7). HDMA 5: line distance of the status area; 6: map and
sprites only inside the field; 7: brightness of the field alone (fades, and picture off for uploads while the field is dark).
Tiles: same bytes. Colours GGGRRRBBB to 15 bits: each part v*4 + v/2. Cell: palette in bits 10-12, tile in 0-9.
Sprites 16x16: four planes of 16 words each become four 8x8 tiles.
