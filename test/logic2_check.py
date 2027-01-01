#!/usr/bin/env python3
"""logic2_check.py KNOWN.txt [--learn] NAME=RESULT_DIR ...   Ys Book II: the logic's memory against the original's (port/run_lock.sh), with a verdict.
* The player's own things (experience, gold, life, strength, story flags, bag and hands, place) must be the original's in every step: the comparison
  goes on with the original's values after each step, so a wrong rule shows only in the step where it acts (a hit: once). Only what KNOWN.txt names for a stretch may differ, for six steps at most (ii_s19:
  the values of a saved game under the arrow come five steps later). Until 2026-12-30 six steps were allowed everywhere, and one point of life too little per hit went through (faulty ROM `hurt`).
* Everything else that differs must be scratch memory or stand in KNOWN.txt (stretch: addresses), which was looked through by hand (docs/YS2.md).
* In dark rooms the original has tasks for its light that ours does not have, so tables with a place per task are shifted there: KNOWN.txt says "dark", and only the player's own things count."""
import os, re, sys
OWN = [(0x2071, 0x2074), (0x2ABB, 0x2ADC), (0x2C41, 0x2C50), (0x2C73, 0x2C76)]; SCRATCH = re.compile(r'2F[3-7]|2070|20[EF]|2C3E|3675|202[01]|2080|203[6-9BC]')
known = {}; f, *a = sys.argv[1:]; learn = '--learn' in a; a = [x for x in a if x != '--learn']; bad = skipped = 0; out = []
if os.path.exists(f):
    for l in open(f):
        if ':' in l and l[0] != '#': n, v = l.split(':', 1); known[n.strip()] = set(v.split())
for x in a:
    n, d = x.split('=', 1); t = open(d + '/result.txt', errors='replace').read() if os.path.exists(d + '/result.txt') else ''; m = re.search(r'done after pass (\d+) of (\d+)', t)
    if 'none' in known.get(n, ()): print(f'{n}: not compared (the recording cannot be followed to its end)'); skipped += 1; continue
    if not m and learn and 'TRAP' not in t: out.append(f'{n}: none'); continue
    if not m or 'TRAP' in t: print(f'{n}: WRONG, {"a trap" if "TRAP" in t else "it did not come to the end"}'); bad += 1; continue
    D = {q[1]: (int(q[2]), q[0]) for q in re.finditer(r'(\w{4}) first at pass .*?; (\d+) times', t)}; own = [D[k][1] for k in D if any(lo <= int(k, 16) <= hi for lo, hi in OWN) and not (k in known.get(n, ()) and D[k][0] <= 6)]
    rest = {k for k in D if not SCRATCH.match(k) and (learn or not any(lo <= int(k, 16) <= hi for lo, hi in OWN))}; dark = len(rest) > 300 if learn else 'dark' in known.get(n, ())
    if learn: out.append(f'{n}: ' + ('dark' if dark else ' '.join(sorted(rest))))
    new = set() if dark or learn else rest - known.get(n, set()); w = own or new; bad += bool(w)
    print(f'{n}: {"WRONG" if w else "right"}, {int(m[1]) + 1} steps' + (', in the dark: only the player\'s own things compared' if dark else '') + (f'; his own: {own[:4]}' if own else '') + (f'; new: {[D[k][1] for k in sorted(new)][:4]}' if new else ''))
if learn: open(f, 'w', newline='\n').write('# addresses of the original\'s memory that may differ, by stretch (test/logic2_check.py)\n' + '\n'.join(out) + '\n')
print(f'logic: {len(a) - bad - skipped} of {len(a) - skipped} stretches right, {skipped} not compared'); sys.exit(bad > 0)
