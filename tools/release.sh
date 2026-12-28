#!/usr/bin/env bash
# release.sh   the two builds go to release/ under the games' names (always the same: the emulator looks for saves by them)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
R=$YSD/release; mkdir -p $R; cp $YS_HOME/build/ys-snes.sfc "$R/Ys Book I.sfc"; cp $YS_HOME/ii/build/ys-snes.sfc "$R/Ys Book II.sfc"
for n in "Ys Book I" "Ys Book II"; do python3 -c "import sys, zlib; d = open(sys.argv[1], 'rb').read(); print(sys.argv[1].split('/')[-1], len(d) // 1024, 'KB, CRC32 %08X' % zlib.crc32(d))" "$R/$n.sfc"; done
