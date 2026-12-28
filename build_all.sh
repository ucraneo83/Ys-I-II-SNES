#!/usr/bin/env bash
# build_all.sh IMAGE.chd   both ROMs from your own disc image, each in a folder of its own: release/Ys Book I and release/Ys Book II. See docs/BUILD.md.
# Every step is skipped if its result is there already, so it can be stopped and started again. Everything in between lies in YS_HOME (default ~/ys).
set -e; cd "$(dirname "${BASH_SOURCE[0]}")"; export YSD=$PWD YS_HOME=${YS_HOME:-$HOME/ys}; H=$YS_HOME; R=$H/reference; F=$H/film
say() { echo "[$(date +%H:%M:%S)] $*"; }
stop() { echo "stopped: $*" >&2; exit 1; }
case "$YSD$YS_HOME" in *' '*) stop "neither this folder nor YS_HOME may have a space in its name";; esac
for c in git gcc python3 awk; do command -v $c > /dev/null || stop "$c is missing"; done
python3 -c 'import numpy, PIL' 2> /dev/null || stop "python3 needs numpy and Pillow"
mkdir -p $R $H/tools $H/build $H/ii/build $F "release/Ys Book I" "release/Ys Book II"
P=${PVSNESLIB_HOME:-$H/tools/pvsneslib}; [ -e $P/devkitsnes/bin/wla-65816 ] || stop "PVSnesLib not found in $P (set PVSNESLIB_HOME)"
[ -e $H/tools/pvsneslib ] || ln -s "$(cd $P && pwd)" $H/tools/pvsneslib
if [ -n "$1" ]; then [ -s "$1" ] || stop "$1 is not there"; ln -sf "$(realpath "$1")" $R/disc.chd; fi; [ -s $R/disc.chd ] || stop "say which disc image: build_all.sh IMAGE.chd"

say "the tools of Fabiano Gelain (MIT)"
get() { [ -d $R/$1/.git ] || git clone -q https://github.com/Fabiano-Gelain/$1.git $R/$1; [ "$(git -C $R/$1 rev-parse HEAD)" = $2 ] || git -C $R/$1 checkout -q $2; }
get PCERecomp 1b9d25ab1c099a405f1b1b0a6add67889db6cc02; get YsRecomp 70df31d68af5be427421d0922597c9362c6044b0

say "the disc: program data, tracks"
G=$R/ys_pce_data.bin; [ -s $G ] || { python3 tools/chd_cd.py $R/disc.chd data $G.tmp; mv $G.tmp $G; }
[ "$(sha256sum < $G | cut -c1-64)" = 3fc19ebb7125721c557a0ddff9844baa0fbe31bde6c1ad9a36ecfc99f19072bf ] || stop "this is not the disc \"Ys Book I & II\" (USA, PC-Engine CD / TurboGrafx-CD) that the port is made from"
[ -s $R/ys_cue/ys.cue ] || { rm -rf "${R:?}/cue.tmp"; python3 tools/chd_cd.py $R/disc.chd cue $R/cue.tmp; mv $R/cue.tmp $R/ys_cue; }
[ -s $H/analysis.pickle ] || { say "the original's program: what is code"; python3 port/analyse.py $R $H/analysis.tmp; mv $H/analysis.tmp $H/analysis.pickle; }
[ -s $H/access/ys1.pickle ] || { say "the original's program: what it touches while it runs"; bash port/run_access.sh 1 session_20261020_221359; python3 port/access_report.py $H/analysis.pickle $H/access/session_20261020_221359.acc > $H/access/report.txt; }

say "sound effects (both games' sounds, played once each by the original's own driver)"
[ "$(ls $H/snd/*_*.txt 2> /dev/null | wc -l)" -ge 41 ] || bash port/run_snd_all.sh
[ -e $H/snd2/done ] || { bash port/snd2.sh > $H/snd2.log 2>&1; touch $H/snd2/done; }

say "the CD's music and speech"
[ -e $H/msu/done ] || { python3 tools/build_msu.py $R/disc.chd $G $H/msu; touch $H/msu/done; }
[ -s $H/stream/stream.bin ] || { python3 tools/build_stream.py $H/msu $H/stream.tmp; rm -rf "${H:?}/stream"; mv $H/stream.tmp $H/stream; }
[ -s $H/stream2/stream.bin ] || { YS_BOOK=2 python3 tools/build_stream.py $H/msu $H/stream2.tmp; rm -rf "${H:?}/stream2"; mv $H/stream2.tmp $H/stream2; }

say "the cutscenes, recorded from the original"
[ -s $F/title_line.png ] || python3 tools/title_line.py $G $F/title_line.png
for n in intro title start begin two2 two3 end two1; do [ -s $F/$n.bin ] || bash port/record_all.sh $n; done

say "Ys Book I"; bash tools/build.sh; cp $H/build/ys-snes.sfc "release/Ys Book I/Ys Book I.sfc"
say "Ys Book II"; bash port/film2.sh; bash tools/build2.sh; cp $H/ii/build/ys-snes.sfc "release/Ys Book II/Ys Book II.sfc"
say "done"; for n in "Ys Book I" "Ys Book II"; do python3 -c "import sys, zlib; print(sys.argv[1], '%08X' % zlib.crc32(open(sys.argv[1], 'rb').read()))" "release/$n/$n.sfc"; done
