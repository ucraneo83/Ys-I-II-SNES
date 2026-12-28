#!/usr/bin/env bash
# run_title.sh BOOK WAY ...   test/title.lua, one way after the other; pictures of the stations in a row: reference/title_BOOK_WAY.png
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
K=$1; shift; T=$YSD/test; B=${YS_BUILD:-$YS_HOME/build}; [ $K = 2 ] && B=${YS_BUILD:-$YS_HOME/ii/build}; A=play_a2; [ $K = 2 ] && A=play_ii_s0
for w in "$@"; do O=$YS_HOME/test/title_${K}_$w; mkdir -p $O; rm -rf "${O:?}"/home "${O:?}"/*.png "${O:?}"/rom; mkdir -p $O/home/Saves $O/rom; cp $B/ys-snes.sfc $O/rom/title.sfc; [ $w = continue ] && cp $YS_HOME/test/home_$A/Saves/ys-snes.srm $O/home/Saves/title.srm
  YS_WAY=$w YS_OUT=$O YS_VARS=$B/vars.txt timeout ${LIMIT:-280} nice ${YS_EMU:-$HOME/emu/harness}/mesenh-exlo $O/home $O/rom/title.sfc $T/title.lua $((${LIMIT:-280} - 5)) > $O/log 2>&1; echo "== book $K, $w: $(tail -1 $O/title.txt)"; [ -n "$SHOW" ] && cat $O/title.txt
  python3 - $O $T/../reference/title_${K}_$w.png <<'PY'
import sys,glob,os; from PIL import Image, ImageDraw
F=sorted(glob.glob(sys.argv[1]+'/*.png'),key=os.path.getmtime)[:24]; S=Image.new('RGB',(4*260,-(-len(F)//4)*240)); d=ImageDraw.Draw(S)
for i,f in enumerate(F): im=Image.open(f).convert('RGB'); im=im.resize((256,im.height*256//im.width),0); S.paste(im,(i%4*260,i//4*240)); d.text((i%4*260+2,i//4*240+1),os.path.basename(f)[:-4],fill=(255,255,0))
S.save(sys.argv[2])
PY
done
