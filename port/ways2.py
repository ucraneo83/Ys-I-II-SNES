"""ways2.py SCENE X Y  SCENE X Y   Ys II: the way over stairs and exits as steps for the scripted player (play.lua): stairs X Y DIR, exit SCENE ENTRY. The map is walked by the original's own rule (ysscenes.py: step), doors that need something are taken as they lie on the disc"""
import os, sys, collections; os.environ['YS_BOOK'] = '2'; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)) + '/../tools'); from ysscenes import *
D = open(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/reference/ys_pce_data.bin'), 'rb').read(); T = scene_table(D); A = {}; M = {}; E = collections.defaultdict(list)
for l in open(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '/ii/build/exits.txt')): v = l.split(); E[int(v[0])].append((int(v[2]), int(v[3]), int(v[4]), int(v[5]), v[6], int(v[7]), int(v[8]), int(v[9]) if len(v) > 9 else None, int(v[10]) if len(v) > 10 else None, int(v[1])))
def scene(i):
    if i not in M: f, k = T[i]; a = A.setdefault(f, Area(D, f)); s = Scene(a, k); M[i] = Map(a, s.map), TileSet(a, s.tiles), s
    return M[i]
FL = {}
def flood(i, x, y):              # cells he can reach
    if (i, x, y) not in FL: FL[i, x, y] = flood1(i, x, y)
    return FL[i, x, y]
def flood1(i, x, y):
    m, t, _ = scene(i); seen = {(x, y, 0)}; q = collections.deque(seen); cells = {(x, y): 0}
    while q:
        cx, cy, l = q.popleft()
        for d in range(4):
            if d == 1 and i in (11, 12) and not os.getenv("YS_SHOES") and any(m.at(cx, cy - q) in (0x8D, 0x9D) for q in (0, 1)): continue      # a slope of ice: up only with the shoes
            r, nl = step(m, t, cx, cy, d, l)
            if r is None: continue
            if i in (27, 28, 29) and not os.getenv("YS_DRY") and t.flags[m.at(cx + DX[r], cy + DY[r])] & 0x3F == 0x30: continue      # the canal is full of water: its stairs are shut (YS_DRY=1: let out)
            if WALL and (i, cx + DX[r], cy + DY[r]) in WALL: continue
            n = (cx + DX[r], cy + DY[r], nl)
            if n not in seen: seen.add(n); q.append(n); cells.setdefault(n[:2], cells[cx, cy] + 1)
    return cells
SHUT = set((os.getenv("YS_SHUT") or "").split())      # YS_SHUT="19:15 ...": exits that are locked
for _i in list(E): E[_i] = [v for v in E[_i] if f"{_i}:{v[9]}" not in SHUT]
WALL = {(int(a), int(b), int(c)) for a, b, c in (w.split(",") for w in (os.getenv("YS_WALL") or "").split())}      # YS_WALL="SCENE,X,Y ...": cells where somebody bars the way
OPP = {'U': (0, 1), 'D': (0, -1), 'L': (1, 0), 'R': (-1, 0)}
def arrive(i, e):                 # where he stands after coming in by entry e: in front of the exit
    x = next((v for v in E[i] if v[9] == e), None); s = scene(i)[2]
    if e < len(s.trig): t = s.trig[e]; return t[0] + t[2] // 2, t[1] + (t[3] // 2)
    return None
def out_of(i, e):                 # a few cells around the entry: he walks on by himself first
    p = arrive(i, e)
    if p is None: return []
    k = next((v[4] for v in E[i] if v[9] == e), "U"); f = {"U": lambda a, b: b >= 0 and abs(a) < 2, "D": lambda a, b: b <= 0 and abs(a) < 2, "L": lambda a, b: a >= 0 and abs(b) < 2, "R": lambda a, b: a <= 0 and abs(b) < 2}[k]      # on the side from which one goes in
    return [(p[0] + a, p[1] + b) for b in range(-3, 4) for a in range(-3, 4) if f(a, b)]
s0, x0, y0, s1, x1, y1 = map(int, sys.argv[1:7]); Q = [(0, s0, x0, y0, [])]; done = {}; import heapq
while Q:
    c, i, x, y, w = heapq.heappop(Q); cells = flood(i, x, y); key = (i, min(cells), len(cells))
    if key in done: continue
    done[key] = c
    if i == s1 and (near := [cells[p] for p in cells if abs(p[0] - x1) <= 2 and abs(p[1] - y1) <= 2]): print('\n'.join(w)); print(f'# {len(w)} steps, about {c + min(near)} cells'); break
    for ex, ey, ew, eh, d, j, en, tx, ty, n in E[i]:
        hit = [cells[p] for p in cells if ex - 1 <= p[0] <= ex + ew and ey - 1 <= p[1] <= ey + eh]
        if not hit: continue
        best = max(out_of(j, en), key=lambda p: len(flood(j, *p)) if j not in () else 0, default=None) if j < 48 else None
        if best: heapq.heappush(Q, (c + min(hit) + 8, j, best[0], best[1], w + [f'exit {j} {en}' if j != i else f'stairs {ex + ew // 2} {ey + (0 if d == "U" else eh - 1)} {dict(U="up", D="down", L="left", R="right")[d]}']))
else: print('no way; reached', sorted({k[0] for k in done}))
