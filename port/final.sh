#!/usr/bin/env bash
# final.sh   the last checks of a build: a long fight with a death, the jump buttons, all scenes; then the ROM goes to release/
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
P=$YSD; T=$YS_HOME/test
bash $P/port/run_all_scenes.sh > $T/all.out 2>&1                  # two emulators at a time (JOBS)
{ bash $P/port/run_fight.sh 4500 1 > $T/fight.out 2>&1; bash $P/test/run_fade.sh > $T/fade.out 2>&1; } & { bash $P/test/run_jump.sh > $T/jump.out 2>&1; bash $P/test/run_panel.sh 1 > $T/panel.out 2>&1; } & wait
bash $P/port/run_storymap.sh; bash $P/port/run_saves.sh; cat $T/panel.out $T/fade.out; tail -1 $T/look_fight/look.txt; grep -c 'exp' $T/look_fight/look.txt | sed 's/$/ changes of life, experience or gold seen/'; grep -A2 'dead 0' $T/look_fight/look.txt | head -3; cat $T/jump.out $T/all.out
python3 -c "import zlib,sys; d=open(sys.argv[1],'rb').read(); print('tested build', len(d)//1024, 'KB, CRC32 %08X' % zlib.crc32(d))" $YS_HOME/build/ys-snes.sfc          # (tools/release.sh puts it into release/)
python3 - $T $P/release/enemies_and_people.png <<'PY'
import glob, sys
from PIL import Image
T = sys.argv[1]; f = sorted(glob.glob(T + '/look_fight/0*.png')); pick = [f[1], f[5], T + '/scenes_a/s00.png', T + '/scenes_a/s04.png', T + '/scenes_a/s02.png', T + '/scenes_b/s21.png']
s = Image.new('RGB', (3 * 264 - 8, 2 * 232 - 8), (40, 40, 40))
for i, x in enumerate(pick): s.paste(Image.open(x).convert('RGB').crop((0, 7, 256, 231)), (i % 3 * 264, i // 3 * 232))
s.resize((s.width * 2, s.height * 2), 0).save(sys.argv[2])
PY
