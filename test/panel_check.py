#!/usr/bin/env python3
"""panel_check.py plan DIR SEED | check DIR : status area against a drawing made from the original's video memory"""
import os, random, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../tools')
from ysmap import State
import conv_ui
D = sys.argv[2]
if sys.argv[1] == 'plan':
    r = random.Random(int(sys.argv[3])); L = []
    for k in range(10):
        mx = r.choice([1, 20, 255, r.randrange(1, 256)]); em = r.choice([0, 50, 255, r.randrange(1, 256)]); nx = r.randrange(1, 100000); ex = r.randrange(nx)
        v = dict(scene=r.randrange(57), lv=r.randrange(62), hpmax=mx, hp=r.choice([0, 1, mx, r.randrange(mx + 1)]), expl=ex & 65535, exph=ex >> 16, nextl=nx & 65535, nexth=nx >> 16, gold=r.randrange(65536),
                 strg=r.randrange(256), defn=r.randrange(256), eqsw=r.choice([255, r.randrange(5)]), eqsh=r.choice([255, r.randrange(5)]), eqar=r.choice([255, r.randrange(5)]), eqri=r.choice([255, r.randrange(5)]), ehpmax=em, ehp=r.randrange(em + 1))
        v['eqit'] = r.choice([255, 0x1E, 0x2C, *[r.randrange(0x14, 0x32)] * 5])
        L.append(' '.join(f'{a}={b}' for a, b in v.items()))
    open(D + '/values.txt', 'w').write('\n'.join(L) + '\n'); sys.exit()
H = os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/states/'); s, m = State(H + 'field.bin'), State(H + 'menu.bin'); rgb = lambda c: (c >> 3 & 7, c >> 6 & 7, c & 7)
def tile(st, n):
    b = st.vb[n * 32:n * 32 + 32]; return np.array([[sum((b[y * 2 + q] >> (7 - x) & 1) << k for k, q in ((0, 0), (1, 1), (2, 16), (3, 17))) for x in range(8)] for y in range(8)])
p15 = [s.colors[15 * 16 + i] for i in range(16)]; p15[15] = 0x1FF; p10 = [m.colors[10 * 16 + i] for i in range(16)]
col = {'white': rgb(p15[15]), 'yellow': rgb(p15[4]), 'orange': rgb(p15[12]), 'magenta': rgb(p15[9]), 'cyan': rgb(p10[10]), 'green': rgb(p10[13])}
def num(c): return 449 + int(c) if c.isdigit() else {':': 459, '/': 460}.get(c) or (461 + ord(c) - 65 if c < 'D' else 465 + ord(c) - 68)
def text(im, x, y, t, c):
    for k, g in enumerate(t):
        if g != ' ': im[y:y + 8, x + k * 8:x + k * 8 + 8][tile(s, num(g)) > 0] = col[c]
def bar(im, x, y, v, mx, a, b):
    n = v * 88 // mx; im[y:y + 7, x + 7:x + 97] = 0; im[y, x + 7:x + 97] = im[y + 6, x + 7:x + 97] = (7, 7, 7); im[y:y + 7, x + 7] = im[y:y + 7, x + 96] = (7, 7, 7)
    im[y + 1:y + 4, x + 8:x + 8 + n] = rgb(p15[a]); im[y + 4:y + 6, x + 8:x + 8 + n] = rgb(p15[b])
# the item in his hand: 16x16 dots from the disc (file 14, the fourth set of the menus' pictures; the table of picture and colour set 10 or 11 for all 50 things)
from ysarea import Area
disc = open(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/reference/ys_pce_data.bin'), 'rb').read(); a14 = Area(disc, 14); pics = bytes(a14.unpack(a14.u(a14.u(6) + 6))); z = disc.index(bytes(range(20)) + bytes(range(24, 30))); things = disc[z:z + 50]
def item(n):
    g = np.zeros((16, 16), int)
    for q in range(4):
        b = pics[((things[n] & 63) * 4 + q) * 32:][:32]
        g[(q >> 1) * 8:][:8, (q & 1) * 8:][:, :8] = [[sum((b[y * 2 + o] >> (7 - x) & 1) << k for k, o in ((0, 0), (1, 1), (2, 16), (3, 17))) for x in range(8)] for y in range(8)]
    return g, [rgb(m.colors[(10 + (things[n] >> 6)) * 16 + i]) for i in range(16)]
bad = 0; L = open(D + '/values.txt').read().split('\n')[:-1]; dead = [q[0] for q in open(D + '/dead.txt')]
at = [int(q.split()[2]) for q in open(D + '/dead.txt')]      # (a boss room cannot be left: the place he is in counts)
if len(at) < len(L): print(f'status area: NOT FINISHED, {len(at)} of {len(L)} rounds'); sys.exit(1)
def differs(i, v):      # the dots of the picture that are not as these values want them
    im = np.zeros((64, 256, 3), int); ex, nx = v['expl'] | v['exph'] << 16, v['nextl'] | v['nexth'] << 16
    text(im, 8, 2, conv_ui.PLACES.get(at[i], 'DARM TOWER'), 'cyan'); text(im, 160, 2, f"GOLD {v['gold']:05}", 'yellow')
    text(im, 8, 12, f"LV {(v['lv'] + 1) % 100:02}", 'green'); text(im, 56, 12, f"HP {v['hp']:03}/{v['hpmax']:03}", 'white'); bar(im, 144, 12, v['hp'], v['hpmax'], 12, 10)
    text(im, 8, 22, f'EXP {ex:05}', 'white'); text(im, 96, 22, f'NEXT {nx - ex:05}', 'white'); text(im, 8, 32, f"STR {v['strg']:03}", 'orange'); text(im, 72, 32, f"DEF {v['defn']:03}", 'orange')
    for k, n in enumerate(('eqsw', 'eqsh', 'eqar', 'eqri')):
        if v[n] != 255:
            for q in range(4): t = tile(m, 0x670 + (k * 5 + v[n]) * 4 + q); X, Y = 136 + k * 24 + (q & 1) * 8, 32 + (q >> 1) * 8; im[Y:Y + 8, X:X + 8] = np.where(t[..., None] > 0, np.array([rgb(c) for c in p10])[t], 0)
    loose = None
    if v['eqit'] != 255:
        g, c = item(v['eqit']); im[32:48, 232:248] = np.where(g[..., None] > 0, np.array(c)[g], 0); loose = g if things[v['eqit']] >> 6 else None
    if dead[i] == '1': text(im, 8, 52, 'GAME OVER    PRESS START', 'orange')
    elif v['ehpmax']: text(im, 8, 52, 'ENEMY', 'magenta'); text(im, 72, 52, f"HP {v['ehp']:03}", 'white'); bar(im, 144, 52, v['ehp'], v['ehpmax'], 9, 8)
    a = np.array(Image.open(f'{D}/p{i + 1}.png').convert('RGB')); a = a[(a.shape[0] - 224) // 2:][:224][160:] >> 5; d = (a != im).any(-1)
    if loose is not None: d[32:48, 232:248] = (loose > 0) != a[32:48, 232:248].any(-1)          # two things have the closest of our colours: their shape has to be right (none of their dots is black)
    return d
had = [dict(zip(q.split()[1::2], q.split()[2::2])) for q in open(D + '/dead.txt')]
for i, l in enumerate(L):
    v = {a: int(b) for a, b in (q.split('=') for q in l.split())}; d = differs(i, v)
    for h in map(int, had[i]['had'].split(',')):          # an enemy hit him just before the picture: the area shows what the game had then
        if d.any() and h < v['hp'] and dead[i] != '1' and not differs(i, {**v, 'hp': h}).any(): print('round', i + 1, 'an enemy hits him: the game had', h, 'life points, the area shows them'); d = differs(i, {**v, 'hp': h})
    if d.any() and v['hp'] < v['hpmax'] and not differs(i, {**v, 'hp': v['hp'] + 1}).any(): continue       # he recovers a point now and then while he stands: exactly one more is right too
    if d.any(): bad += 1; ys, xs = np.nonzero(d); print('round', i + 1, int(d.sum()), 'dots differ, x', xs.min(), xs.max(), 'y', ys.min(), ys.max(), l)
print(f'status area: {len(L)} rounds, {bad} wrong ({dead.count("1")} times dead)'); sys.exit(bad > 0)
