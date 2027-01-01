"""prof.py PROF.txt PROG.sym [N]   the instructions counted by port/prof.lua by routine (label without @), biggest first: share of all, lines of the screen per picture"""
import sys, re, bisect, collections
S = {}
for l in open(sys.argv[2]):
    m = re.match(r'([0-9a-fA-F]{2}):([0-9a-fA-F]{4}) (\S+)', l)
    if m and '@' not in m[3] and not re.fullmatch(r'[-+_]+.*', m[3]): S.setdefault(int(m[1], 16) & 0x7F, []).append((int(m[2], 16), m[3]))
for v in S.values(): v.sort()
C = collections.Counter(); T = 0
for l in open(sys.argv[1]):
    a, c = l.split(); a = int(a, 16); c = int(c); b = a >> 16 & 0x7F; v = S.get(b, []); i = bisect.bisect_right(v, (a & 0xFFFF, '~')) - 1; C[f'{b:02X} ' + (v[i][1] if i >= 0 else f'{a & 0xFF00:04X}')] += c; T += c
print('instructions', T, 'per picture', T // 100)
for k, c in C.most_common(int(sys.argv[3]) if len(sys.argv) > 3 else 45): print(f'{100 * c / T:5.1f} %  {262 * c / T:5.1f} lines a picture  {k}')
