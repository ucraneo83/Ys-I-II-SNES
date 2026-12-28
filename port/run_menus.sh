#!/usr/bin/env bash
# run_menus.sh   the menus as a player sees them -> release/menus.png
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
P=$YSD; T=$YS_HOME/test; S=$YS_HOME/reference/YsRecomp/games/ys/sessions
mkdir -p $T/home_look_load5/Saves; python3 $P/port/brm.py $S/session_20261021_235328.brm $T/home_look_load5/Saves/ys-snes.srm > /dev/null
( YS_POKE="2ABF-2AC5=FF" YS_ENTRY=0 YS_SCENE=1 bash $P/port/run_look.sh menu "150-152 select, 200-202 a, 300-303 right, 340-343 down, 380-383 right, 400-402 b, 460-463 down, 500-502 a, 600-603 right, 640-643 down, 680-683 right" "360 395 660 700" ) > /dev/null 2>&1 &
( YS_KEEP=1 YS_ENTRY=0 YS_SCENE=1 bash $P/port/run_look.sh load5 "150-152 select, 170-172 down, 190-192 down, 210-212 down, 240-242 a, 300-302 down, 320-322 down, 340-342 down, 360-362 down, 400-402 a, 800-840 right" "330 680 850" ) > /dev/null 2>&1 & wait
( YS_POKE="2ABF-2AC5=FF 2C43=01 2C48=63 2C71=02 2C72=01" YS_ENTRY=0 YS_SCENE=1 bash $P/port/run_look.sh potion "150-152 select, 170-172 down, 200-202 a, 260-262 right, 290-292 a, 330-338 b" "360" ) > /dev/null 2>&1 &
( YS_POKE="2C71=02 2C72=01" YS_ENTRY=0 YS_SCENE=1 bash $P/port/run_look.sh stat "150-152 select, 180-182 down, 200-202 down, 230-232 a" "280" ) > /dev/null 2>&1 & wait
c=$(ls $T/dots_chest/p*.png | sed -n '14p')
python3 - $P/release/menus.png $T/look_menu/00395.png $T/look_menu/00700.png $T/look_load5/00330.png $T/look_load5/00850.png $T/look_potion/00360.png $c <<'PY'
import sys; from PIL import Image
s = Image.new('RGB', (3 * 264 - 8, 2 * 232 - 8), (40, 40, 40))
for i, x in enumerate(sys.argv[2:]): s.paste(Image.open(x).convert('RGB').crop((0, 7, 256, 231)), (i % 3 * 264, i // 3 * 232))
s.resize((s.width * 2, s.height * 2), 0).save(sys.argv[1]); print('release/menus.png')
PY
