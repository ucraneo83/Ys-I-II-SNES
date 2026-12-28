#!/usr/bin/env python3
"""late_cells.py NAME   (after DELAYS=0,1 run_compare.sh NAME) things the original writes straight into the video memory show one frame earlier than ours.
For every picture of the original: dots that differ from ours of the pass before (offset 1), and those of them that are still wrong one pass later (offset 0)"""
import glob, os, sys, numpy as np
from PIL import Image
n = sys.argv[1]; H = os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/'); O = H + f'test/dots_{n}/'; L = H + f'loop/{n}.pics/'
src = open(os.path.dirname(os.path.abspath(__file__)) + '/dots_check.py').read(); sys.argv = ['x', O, L, '/dev/null', '1']
ns = {'__name__': 'x'}; exec(compile(src.split('\nfor d in')[0] if '\nfor d in' in src else src, 'dots_check', 'exec'), ns)
diff, fr = ns['diff1'], [int(x) for x in open(O + 'frames.txt')]; at = {}
for f in glob.glob(O + 'p*.png'): p = int(f[-9:-4]); at.setdefault(fr[p], p)
tot = bad = 0; worst = []
for f in sorted(glob.glob(L + 'q*.ppm')):
    q = int(f[-10:-4]); a, b = at.get(q - 1), at.get(q)
    if a is None or b is None: continue
    x, y = diff(a, 1, 0), diff(b, 0, 0)
    if x is None or y is None or x[0].shape != y[0].shape: continue
    tot += 1; r = int((x[0] & y[0]).sum()); bad += r > 0; worst.append((r, int(x[0].sum()), a))
print(f'{n}: {tot} pictures, {sum(w[1] > 0 for w in worst)} differ, {bad} of them also one pass later; worst (wrong in both, wrong, pass)', sorted(worst)[-4:])
