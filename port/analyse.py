#!/usr/bin/env python3
"""Analyse all the game's code once and keep the result: analyse.py REFERENCE_DIR OUT.pickle
Uses the disc map and analysis of PCERecomp (MIT)."""
import argparse, os, pickle, sys, tempfile, time
R = sys.argv[1]; sys.path.insert(0, R + '/PCERecomp/tools/recomp')
import recomp
with tempfile.NamedTemporaryFile(suffix='.pce', delete=False) as t: t.write(b'\x60' * 0x40000)
t0 = time.time()
prog, an = recomp.disc_program(argparse.Namespace(rom=t.name, cd=R + '/ys_cue/ys.cue', map=R + '/YsRecomp/games/ys/disc.toml', config=None))
os.unlink(t.name)
def byte(b, o):
    try: return prog.read(b, o)
    except ValueError: return 0
out = dict(code=sorted((p.page, p.bank, p.offset) for p in an.code), names={b: prog.load_name(b) for b in {p.bank for p in an.code}},
           targets={(p.page, p.bank, p.offset): [(q.page, q.bank, q.offset) for q in v] for p, v in an.targets.items()},
           tables={(p.page, p.bank, p.offset): [(q.page, q.bank, q.offset) for q in v] for p, v in an.tables.items()},
           weak=sorted((p.page, p.bank, p.offset) for p in an.weak), modified=sorted(an.modified),
           bytes={b: bytes(byte(b, o) for o in range(0x2000)) for b in {p.bank for p in an.code}}, real={b: prog.real_bank(b) for b in {p.bank for p in an.code}})
pickle.dump(out, open(sys.argv[2], 'wb')); print(len(out['code']), 'instructions,', len(out['names']), 'banks,', round(time.time() - t0), 's')
