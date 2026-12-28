#!/usr/bin/env bash
# play2.sh NAME ROUTE [START]   the scripted player in Ys II (run_play.sh); pictures of its "save" steps in reference/play2_NAME.png
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
export YS_BOOK=2 YS_BUILD=${YS_BUILD:-$YS_HOME/ii/build}; D=$YSD; O=$YS_HOME/test/play_ii_$1; LIMIT=${LIMIT:-100} TAIL=${TAIL:-24} bash $D/port/run_play.sh ii_$1 $2 $3
python3 - $O $1 <<'PY'
import glob, os, sys; from PIL import Image, ImageDraw
f = sorted(glob.glob(sys.argv[1] + '/*.png'), key=os.path.getmtime)[-12:]
if f:
    n = min(4, len(f)); o = Image.new('RGB', (n * 388, 362 * -(-len(f) // n)), (90, 90, 90)); d = ImageDraw.Draw(o)
    for k, x in enumerate(f): o.paste(Image.open(x).convert('RGB').resize((384, 358)), (k % n * 388, k // n * 362)); d.text((k % n * 388 + 4, k // n * 362 + 3), os.path.basename(x)[:-4], fill=(255, 255, 0))
    o.save(f'{os.environ["YSD"]}/reference/play2_{sys.argv[2]}.png'); print(len(f), 'pictures')
PY
