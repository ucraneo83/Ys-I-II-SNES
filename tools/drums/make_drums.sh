#!/usr/bin/env bash
# make_drums.sh [BOOK:PIECE ...]   the drums of the CD's looped songs for the SNES's sound chip, from your own disc, in one go (docs/DRUMS.md). Without pieces: all of both games. Afterwards tools/build.sh and tools/build2.sh take them by themselves.
# First build_all.sh has to have run (it takes the songs from the disc: YS_HOME/msu). Further needs: g++, and a Python with torch, demucs, scipy, soundfile and numpy (docs/BUILD.md); YS_PY says which (default python3).
# Stopped or broken off: start it again, it goes on with the piece it was at. Finished drums are never made anew; to do so, take YS_HOME/drums (Ys I) or YS_HOME/drums2 (Ys II) away first.
#   YS_DRUMWORK  where everything in between lies (default YS_HOME/drumwork, about 1.5 GB)   YS_DRUMOUT  where the results go (default YS_HOME)   THREADS  cores for the separation (4)
#   YS_MESEN     the sources of Mesen 2 if you have them: its emulation of the sound chip plays the drums here (GPL 3, used as a tool, no part of the ROMs); else they are fetched
set -e; export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}; T=$YSD/tools/drums; W=${YS_DRUMWORK:-$YS_HOME/drumwork}; OUT=${YS_DRUMOUT:-$YS_HOME}; PY=${YS_PY:-python3}; export YS_CHIP=${YS_CHIP:-$YS_HOME/drumchip} THREADS=${THREADS:-4} OMP_NUM_THREADS=${OMP_NUM_THREADS:-2}
say() { echo "[$(date +%H:%M:%S)] $*"; }; stop() { echo "stopped: $*" >&2; exit 1; }
case "$W$OUT$YS_CHIP" in *' '*) stop "the folders must not have a space in their names";; esac
ALL="1:3 1:4 1:5 1:7 1:17 1:19 2:8 2:9 2:10 2:11 2:12 2:13 2:14 2:15 2:16 2:17 2:20"; [ $# -gt 0 ] || set -- $ALL          # (6 and 18 of Ys I have no drums whose treble is worth it)
for q in "$@"; do case " $ALL " in *" $q "*) ;; *) stop "$q: BOOK:PIECE has to be one of $ALL";; esac; done
for c in gcc g++ git python3; do command -v $c > /dev/null || stop "$c is missing"; done
$PY -c 'import numpy, scipy, soundfile, torch, demucs' 2> /dev/null || stop "$PY has not all of torch, demucs, scipy, soundfile, numpy (docs/BUILD.md)"
for q in "$@"; do [ -s "$YS_HOME/msu/ys-snes-${q#*:}.pcm" ] || stop "the songs are not there ($YS_HOME/msu): run build_all.sh first"; done
mkdir -p "$W" "$OUT/drums" "$OUT/drums2" "$YS_CHIP"; S=$T; case "$PY" in *.exe) S=$(wslpath -w "$T"); export WSLENV=$WSLENV:YS_HOME:YS_CHIP:YS_DEMUCS:THREADS:OMP_NUM_THREADS:MAXB;; esac          # (a Python of Windows, called from WSL)
if [ ! -x "$YS_CHIP/dspplay" ] || [ ! -x "$YS_CHIP/brr" ]; then
  if [ -z "$YS_MESEN" ]; then say "the sound chip's emulation (Mesen 2)"; V=b9fa69ddc6d0a331fb103fdb5eef6904305703c2; export YS_MESEN=$YS_CHIP/Mesen2; [ -s "$YS_MESEN/Core/SNES/DSP/Dsp.cpp" ] || { rm -rf "${YS_CHIP:?}/Mesen2"; git init -q "$YS_MESEN"; G="git -C $YS_MESEN"; $G remote add origin ${YS_MESEN_URL:-https://github.com/SourMesen/Mesen2}; $G sparse-checkout set --no-cone /Core/SNES/DSP/; $G fetch -q --depth 1 --filter=blob:none origin $V; $G checkout -q $V; }; fi
  bash "$T/mkdsp.sh"; fi
cd "$W"; py() { f=$1; shift; echo "== $f $*" >> "log$n.txt"; $PY "$S$([ "$S" = "$T" ] && echo / || echo \\)$f.py" "$@" < /dev/null >> "log$n.txt" 2>&1 || { tail -4 "log$n.txt"; stop "$f.py at piece $n; everything it said: $W/log$n.txt"; }; }
i=0; for q in "$@"; do i=$((i + 1)); b=${q%:*}; n=${q#*:}; o=$OUT/drums; [ $b = 2 ] && o=$OUT/drums2
  [ -s "$o/$n/meta.txt" ] && { say "$i of $#: Ys $b, song $n is there"; continue; }; say "$i of $#: Ys $b, song $n"; mkdir -p tmp$n
  if [ ! -s tmp$n/drums.ok ]; then : > "log$n.txt"; [ -s in/t${n}l.wav ] || python3 "$T/excerpt.py" $n >> "log$n.txt"
    py separate ${n}i ${n}l; py join $n; rm -f strokes.npz; py kinds $n; py drums2 $n t; py hatlook $n; py hatsame $n; py treble $n 5 real; py loo $n write; py instem $n write
    case $n in 3|4|5|7|10) ;; 12) py soft $n 2;; 16) py soft $n 4;; *) py soft $n 3;; esac          # hi-hats that never return exactly (soft.py). 3 and 5 were approved by ear without it, 7 and 10 gain nothing, 4 loses treble
    case $n in 15) export MAXB=13300;; 20) export MAXB=35400;; *) export MAXB=0;; esac; py drumplay $n; echo ok > tmp$n/drums.ok; fi          # MAXB: the belfry has room for so much beside its bell, the ending song that much for all its strokes
  tail -1 "log$n.txt"; bash "$T/finish.sh" $b $n "$o"; done
say "done: $OUT/drums, $OUT/drums2. Now tools/build.sh code and tools/build2.sh code; tools/drumpack.py puts the drums of a game into one file"
