#!/usr/bin/env python3
"""make_hooks2.py ANALYSIS.pickle HOOKS OUT   hooks.txt (Ys I, program $08) for Ys II (program $30): every place and every address inside the texts is moved to its counterpart (map_hooks.py).
SURE: places looked up by hand. Lines of areas are left out (Ys II has its own: hooks2_areas.txt). What cannot be found is marked '# LOOK'"""
import re, sys
sys.argv = [sys.argv[0]] + sys.argv[1:4]; import importlib; M = importlib.import_module('map_hooks')
SURE = {('81', 0x79F2): 0x7A54, ('82', 0x70EF): 0x7193, ('82', 0x70F1): 0x7195, ('82', 0x781E): 0x7863, ('82', 0x7834): 0x7879, ('82', 0x7333): 0x7378, ('80', 0x49F0): 0x49F0, ('83', 0xA474): 0xA4BE, ('83', 0xA11A): 0xA11E, ('80', 0x5CDE): 0x5CE3, ('81', 0x7CD0): 0x7D32, ('81', 0x7BD2): 0x7C34, ('81', 0x7AC8): 0x7B2A, ('81', 0x7ACB): 0x7B2D,
        ('82', 0x7378): 0x73BD, ('82', 0x7037): 0x7081, ('82', 0x60F8): 0x60F8, ('82', 0x638D): 0x6399, ('82', 0x6583): 0x65AD, ('82', 0x67EB): 0x6834, ('82', 0x67E7): 0x6830, ('82', 0x60AF): 0x60AF, ('82', 0x66B7): 0x6700, ('82', 0x7720): 0x7765, ('81', 0x691C): 0x691C, ('81', 0x751E): 0x7520, ('80', 0x4809): 0x4809}
look = []
def move(s, a, near=None):
    """-> (address in Ys II, sure?)"""
    if s == '80' and a < 0x47D7: return a, True
    if (s, a) in SURE: return SURE[s, a], True
    if near and abs(a - near[0]) < 0x40:                       # a neighbour of a place that is known: the same distance, if the code there starts an instruction
        b = near[1] + a - near[0]; i = M.ID[f'program $30 (bank {s})']
        if (b & 0x1FFF) in M.code[i]: return b, True
    r = M.find(M.ID[f'program $08 (bank {s})'], a & 0x1FFF, [M.ID[f'program $30 (bank {s})']])
    if not r: return a, False
    return M.base[s] + r[0][2], r[0][0] > 80 and (len(r) < 2 or r[0][0] - r[1][0] > 6)
out = []
for l in open(sys.argv[2]).read().split('\n'):
    m = re.match(r'(80|81|82|83):([0-9A-F]{4})(\s.*)$', l)
    if not m: (out.append(l) if not re.match(r'A[0-9A-F]{2}:', l) else None); continue
    s, a, rest = m[1], int(m[2], 16), m[3]; b, ok = move(s, a); bad = [] if ok else [f'{a:04X}']; near = (a, b)
    def sub(sp, h, keep):
        c, k = move(sp, int(h, 16), near if sp == s else None); (None if k else bad.append(h)); return keep(c)
    text, _, note = rest.partition(' # ') if ' # ' in rest else (rest, '', '')
    text = re.sub(r'\bnext ([0-9A-F]{4})\b', lambda q: sub(s, q[1], lambda c: f'next {c:04X}'), text)
    text = re.sub(r'\b([LF])(80|81|82)_([0-9A-F]{4})\b', lambda q: sub(q[2], q[3], lambda c: f'{q[1]}{q[2]}_{c:04X}'), text)
    text = re.sub(r'^(\s*task )(80|81|82):([0-9A-F]{4})', lambda q: sub(q[2], q[3], lambda c: f'{q[1]}{q[2]}:{c:04X}'), text)
    if ' jumps ' in text: text = ' jumps ' + ','.join(f'{near[1] + int(x, 16) - near[0]:04X}' for x in text.split()[1].split(','))
    out.append(f'{s}:{b:04X}{text}' + (f' # {note}' if note else '') + (f'      # LOOK {",".join(bad)} (Ys I: {a:04X})' if bad else '')); look += [(s, a, bad)] if bad else []
open(sys.argv[3], 'w').write('\n'.join(out)); print(sum(bool(re.match(r'8', l)) for l in out), 'lines,', len(look), 'to look at:', '; '.join(f'{s}:{a:04X} {",".join(x)}' for s, a, x in look))
