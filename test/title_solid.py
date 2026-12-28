#!/usr/bin/env python3
"""title_solid.py [NAME.pickle]   the title of both games as film_pack.py gets it: the big letters come in stripe by stripe; they have to be complete when the background behind them appears"""
import os, pickle, struct, sys, numpy as np
f = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/film/name.pickle'); src = open(os.path.dirname(os.path.abspath(__file__)) + '/every_picture.py').read(); q = pickle.load(open(f, 'rb')); ns = {'np': np, 'struct': struct, 'blob': q['blob']}
exec(src[src.index('class Snes:'):src.index('S = Snes()')], ns); S = ns['Snes'](); L = []
for f, o in zip(q['frames'], q['ops']):
    S.do(o)
    if 915 <= f <= 965: im = S.draw(); L.append((f, int((im.reshape(-1, 3).min(1) > 26).sum()), float((im[150:200].reshape(-1, 3).max(1) > 0).mean())))          # picture, white dots, how much of the ground is there
assert L and L[0][2] < .5 < L[-1][2], 'the background does not appear in these pictures'
bad = [l for l in L if l[2] > .5 and l[1] != L[-1][1]]; print('title, letters complete when the background appears: ' + (f'WRONG: {len(bad)} pictures, from {bad[0][0]}' if bad else 'right')); sys.exit(bool(bad))
