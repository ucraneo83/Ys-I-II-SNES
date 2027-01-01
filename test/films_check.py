"""films_check.py NEW OLD NAME   (run_films.sh) the same piece, as far on (12 chunks = 0.2 s more or less: a piece may begin a little earlier), and sound where the old one has sound, at every tenth picture of a film; no nonsense in the drums' counters, no program that runs wild"""
import re, sys
def read(d):
    s = open(d + '/films.txt').read(); return {int(m[1]): tuple(map(int, m.groups()[1:])) for m in re.finditer(r'^(\d+) piece (\d+) state (\d+) left (\d+) level (\d+) request (\d+) count (\d+)$', s, re.M)}, s
(N, n), (O, o) = read(sys.argv[1]), read(sys.argv[2]); K = sorted(O); bad = []
if not K or max(r[3] for r in O.values()) < 5: print(sys.argv[3] + ': NOTHING TO COMPARE, the old build has no sound'); sys.exit(1)
if 'WILD' in n: bad.append('the program runs wild (' + re.search('WILD.*', n)[0] + ')')
if n.strip().split('\n')[-1].split()[0] != o.strip().split('\n')[-1].split()[0] or abs(len(N) - len(O)) > 3: bad.append(f'{len(N)} lines instead of {len(O)}')
piece = sum(k not in N or N[k][0] != O[k][0] for k in K); far = sum(k in N and N[k][0] == O[k][0] and abs(N[k][2] - O[k][2]) > 12 for k in K)
lev = lambda R, k, late=0: max([R[j][3] for j in range(k - 30, k + 31 + late, 10) if j in R] or [0]); mute = sum(lev(O, k) >= 5 and lev(N, k, 20) < 2 for k in K); more = sum(lev(O, k) < 1 and lev(N, k) >= 5 for k in K); cnt = sum(r[5] > 40 or r[4] > 60 for r in N.values())          # (a piece may begin up to 0.2 s later, too)
for v, t, m in (piece, 'another piece', 3), (far, 'the piece is elsewhere', 3), (mute, 'silent where there should be sound', 0), (more, 'sound where there should be silence', 3), (cnt, "nonsense in the drums' counters", 0):
    if v > m: bad.append(f'{t}: {v} of {len(K)}')
print(f'{sys.argv[3]}: {10 * len(K)} pictures, {n.strip().splitlines()[-1]}; sound in {sum(lev(N, k) >= 5 for k in K)} of {len(K)} places (old {sum(lev(O, k) >= 5 for k in K)}):', 'WRONG: ' + '; '.join(bad) if bad else 'RIGHT'); sys.exit(bool(bad))
