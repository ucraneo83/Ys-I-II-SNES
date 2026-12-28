#!/usr/bin/env bash
# scan2.sh   all scenes of Ys II, one after the other; after a trap it goes on behind that scene
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
D=$YSD; B=${YS_BUILD:-$YS_HOME/ii/build}; O=$YS_HOME/test/scan2; mkdir -p $O; rm -rf "${O:?}"/*; mkdir -p $O/rom; cp $B/ys-snes.sfc $O/rom/scan2.sfc; a=${1:-0}; z=${2:-47}; end=$((SECONDS + ${MAX:-240}))
while [ $a -le $z ] && [ $SECONDS -lt $end ]; do rm -rf "${O:?}/home"; mkdir -p $O/home; YS_FROM=$a YS_TO=$z YS_OUT=$O YS_VARS=$B/vars.txt YS_SYM=$B/prog.sym timeout 100 nice ${YS_EMU:-$HOME/emu/harness}/mesenh-exlo $O/home $O/rom/scan2.sfc $D/port/scan2.lua 95 > $O/log.txt 2>&1; cat $O/scan.txt >> $O/all.txt; grep -v "^done" $O/scan.txt | grep "TRAP\|still"; l=$(grep -oE "scene [0-9]+" $O/scan.txt | tail -1 | cut -d' ' -f2); [ -z "$l" ] && { echo "scene $a: nothing"; l=$a; }; [ $l -lt $a ] && l=$a; a=$((l + 1)); done
echo "scenes seen: $(grep -c 'area' $O/all.txt | tail -1), pictures: $(ls $O/s*.png 2>/dev/null | wc -l), up to scene $((a - 1))"
python3 - $O <<'PY'
import glob, os, sys; from PIL import Image, ImageDraw
f = sorted(glob.glob(sys.argv[1] + '/s*.png')); o = Image.new('RGB', (8 * 196, 172 * -(-len(f) // 8)), (90, 90, 90)); d = ImageDraw.Draw(o)
for k, x in enumerate(f): i = Image.open(x).convert('RGB').resize((192, 168)); o.paste(i, (k % 8 * 196, k // 8 * 172)); d.text((k % 8 * 196 + 3, k // 8 * 172 + 2), os.path.basename(x)[1:3], fill=(255, 255, 0))
if f: o.save(os.environ['YSD'] + '/reference/scan2.png')
PY
