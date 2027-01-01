#!/usr/bin/env bash
# run_round.sh   the full test round of the build in ~/ys/build: comparisons with the original, faulty ROMs, sounds, tracks of the disc, rooms, saves, status area (two emulators at a time); tools/release.sh releases it
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
cd $YSD/port; T=$YS_HOME/test; ulimit -v $((1536 * 1024)); export OMP_NUM_THREADS=1; date +%H:%M
python3 -c "import zlib,os; print('build CRC32 %08X' % zlib.crc32(open((os.environ['YS_HOME'] + '/build/ys-snes.sfc'),'rb').read()))"
JOBS=${JOBS:-2} ROWS=2 nice bash run_compare.sh > $T/compare_all.txt 2>&1; date +"%H:%M compared"; [ $(grep -c "frames later" $T/compare_all.txt) -ge 30 ] || { echo "the comparisons did not run:"; head -5 $T/compare_all.txt; exit 1; }          # (never again a round that goes on after nothing was compared)
nice bash run_broken.sh > $T/broken_all.txt 2>&1; date +"%H:%M faulty ROMs"
nice bash ../test/run_sound.sh > $T/sound_all.txt 2>&1; { bash ../test/run_disc.sh; bash ../test/run_stream.sh; bash ../test/run_cart.sh; bash ../test/run_snes9x.sh; bash ../test/run_calm.sh; } > $T/disc_all.txt 2>&1; date +"%H:%M sounds"
{ N="Ys Book I"; YS_BOOK=1 python3 $YSD/test/msu_check.py $YS_HOME/build/ys-snes.sfc $YS_HOME/build/vars.txt $YS_HOME/msu_pack/1 "$N" $YS_HOME/lab/msur1 57; YS_BOOK=1 python3 $YSD/test/msu_films.py $YS_HOME/build/ys-snes.sfc $YS_HOME/build/vars.txt $YS_HOME/msu_pack/1 "$N" $YS_HOME/lab/msur1; } 2>&1 | grep "right\|WRONG\|pieces heard" > $T/msu_all.txt; date +"%H:%M the optional soundtrack: $(grep -c right $T/msu_all.txt) right, $(grep -c WRONG $T/msu_all.txt) wrong"          # (nobody ran it for three days: since 2026-12-31 every start with an MSU-1 had crashed)
nice bash final.sh > $T/final_all.txt 2>&1; for k in 1 2 3; do bash ../test/run_panel.sh $k; done > $T/panel_all.txt 2>&1; date +"%H:%M final"
grep -E "^==|equal" $T/compare_all.txt | paste - - | sed -E 's/: clean part.*later: / /; s/, dots different on average/ /' | cut -c4-50 | column -c 150
cut -c1-150 $T/broken_all.txt; cat $T/sound_all.txt $T/disc_all.txt; grep -v "dots differ" $T/panel_all.txt; tail -14 $T/final_all.txt | cut -c1-170
