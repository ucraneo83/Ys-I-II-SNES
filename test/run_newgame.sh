#!/usr/bin/env bash
# run_newgame.sh   NEW GAME in the Snes9x of RetroArch, with the beginning watched to its end, left at once and left in the middle: the game has to follow, never the title. Pictures: reference/newgame_*.png (to look at)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
D=$YSD; O=$YS_HOME/test/newgame; mkdir -p $O; cp ${YS_BUILD:-$YS_HOME/build}/ys-snes.sfc $O/; cd $O; w=${WATCH:-143}          # (START leaves the opening, START completes the title, START takes Beginning)
for q in "whole:300:start,700:start,900:start:$w" "at_once:300:start,700:start,900:start,1200:start:19" "middle:300:start,700:start,900:start,3400:start:55"; do n=${q%%:*}; k=${q#*:}; s=${k##*:}; YS_KEYS="${k%:*}" python3 $D/test/snes9x_film.py $O/ys-snes.sfc $O/v.mp4 16 $s > /dev/null; ffmpeg -loglevel error -y -i v.mp4 -vf "fps=1/4,scale=256:224:flags=neighbor,tile=4x1" -frames:v 1 $D/reference/newgame_$n.png; echo "$n: reference/newgame_$n.png"; done
