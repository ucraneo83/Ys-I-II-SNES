#!/usr/bin/env bash
# run_music.sh [BUILD [ROUTE FROM]]   the music at a change of area, played by the scripted player (Ys I: route a3 from the saved game of a2, field and town). The maintainer's rule (2026-12-31): the same piece goes
# (POKE=PICTURE: from that picture on the game believes to be in another area, so the next change of scene within the area loads it again: the case "the same piece")
# on; for another one the old one is silent at once and the new one begins from its beginning. RIGHT or WRONG at the end. (Before, the old one faded slowly over the next, and went on from there on the way back.)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
export OMP_NUM_THREADS=1 JOBS=${JOBS:-1} YS_BOOK=${YS_BOOK:-1}; P=$YSD/port; B=${1:-$YS_HOME/build}; N=${2:-a3}; F=${3:-y_a2}; R=$YS_HOME/test/music_$(basename $B)_$N${POKE:+_same}; mkdir -p $R; rm -f "${R:?}"/*; cd $P; ulimit -v $((1536 * 1024))
{ echo "do"; cat exp.lua; echo; echo "end"; cat <<LUA
do local f, was = 0, ""; local o = io.open("$R/music.txt", "w"); local ram, dsp, spc = emu.memType.snesWorkRam, emu.memType.spcDspRegisters, emu.memType.spcRam
local function b(a) return emu.read(a, ram) end; local function act() local n = 0; for i = 0x34, 0x39 do if emu.read(i, spc) ~= 0 then n = n + 1 end end; return n end
emu.addEventCallback(function() f = f + 1; if f == tonumber("${POKE:-0}") then emu.write(0x2E49, 0xFE, ram) end; o:write(string.format("%d %d %d %d %d %d %d %d %d %d %d %d\n", f, b(0x2E49), b(0x319B), b(0x1B53), b(0x1B64) | b(0x1B65) << 8, b(0x1B60) | b(0x1B61) << 8, b(0x1B62), emu.read(0xC4, spc), emu.read(0x69, dsp), b(0x319A), act(), b(0x6D))); if f % 200 == 0 then o:flush() end end, emu.eventType.endFrame) end
LUA
} > $R/music.lua
YS_BUILD=$B YS_MSU=$R/music.lua YS_EXP=${YS_EXP:-110} YS_GOLD=${YS_GOLD:-700} YS_LAST=${LAST:-9000} YS_AID=1 LIMIT=${LIMIT:-280} TAIL=1 bash run_play.sh music_$(basename $B)_$N${POKE:+_same} $N $F
python3 $P/../test/music_check.py $R/music.txt $B/stream.inc
