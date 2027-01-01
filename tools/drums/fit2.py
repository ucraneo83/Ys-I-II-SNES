# Ys II: which song in which area, by the scene records (byte 4 of the map header)
import sys, os, collections; os.environ['YS_BOOK'] = '2'; sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + '/tools'); from ysscenes import *
d = open(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/reference/ys_pce_data.bin'), 'rb').read(); T = scene_table(d); A = {}; R = collections.defaultdict(list)
for i, (f, k) in enumerate(T):
    if i >= PLAY: break
    a = A.setdefault(f, Area(d, f)); s = Scene(a, k); R[f].append((i, a.ev[s.map + 4]))
for f in sorted(R): print('area %02X:' % f, ' '.join('%02X:%s' % (i, n if n < 48 else 'chip%02X' % (n - 48)) for i, n in R[f]))
