#!/usr/bin/env bash
# run_sky.sh BUILD OLD [START]   Ys II, the belfry's three skies: the same way on both builds (from the saved game START, default ii_r34), picture against picture. The sky drifts by itself: a picture counts as equal if one of the neighbours in time is
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
D=$YSD; cd $D/port; export YS_BOOK=2 OMP_NUM_THREADS=1 JOBS=1 YS_AID=1 YS_FA=2610 YS_FZ=2950 YS_FS=2 YS_LAST=2955; ulimit -v $((1536 * 1024))
for k in 0 1 2; do for b in "$1" "$2"; do n=ii_sky$k$([ "$b" = "$1" ] && echo a || echo b); YS_SKY=$k YS_BUILD=$YS_HOME/$b YS_MSU=$D/port/sky.lua LIMIT=200 TAIL=1 bash run_play.sh $n ii_p35 ${3:-ii_r34} > /dev/null; done; done
python3 - <<'P'
import glob, os, numpy as np; from PIL import Image; T = (os.environ['YS_HOME'] + '/test/play_ii_sky'); sheet = Image.new('RGB', (4 * 260, 6 * 140))
for k in range(3):
    L = [[np.asarray(Image.open(f).convert('RGB'))[20:154].astype(int) for f in sorted(glob.glob(f'{T}{k}{b}/f*.png'))] for b in 'ab']; n = min(map(len, L)); d = [min(int((np.abs(L[0][i] - L[1][j]).max(2) > 0).sum()) for j in range(max(0, i - 8), min(n, i + 9))) for i in range(8, n - 8)]
    print(f'sky {k}: {n} pictures, equal to one near it in time {sum(x == 0 for x in d)} of {len(d)}, most dots different {max(d)}, on average {np.mean(d):.0f}')
    for b in 0, 1:
        for c in range(4): sheet.paste(Image.fromarray(L[b][c * (n - 1) // 3].astype('uint8')), (c * 260, (k * 2 + b) * 140))
sheet.save('$YSD/reference/sky.png')
P
