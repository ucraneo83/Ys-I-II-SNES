"""boss_speed.py DIR BOOK STRETCH   evaluates run_boss_speed.sh: from the last step of the route before the fight to the boss's last life"""
import os, re, sys
R, book, n = sys.argv[1:4]
play = open(f'{R}/{n}_play.txt', errors='replace').read().splitlines(); a = b = None; alive = False          # alive: his life has been seen above 0. Before, "boss life 0" while he still speaks counted as his end, and the last fight of Ys I was given as 60 steps a second: that was his speech; the fight had 44
for l in play:
    m = re.match(r'(\d+): (.*)', l)
    if not m or b: continue
    if 'done: boss' in l: b = int(m[1])
    elif 'done:' in l: a = int(m[1])
    elif re.search(r'boss life [1-9]', l):
        if not alive: a = int(m[1]) - 120
        alive = True
    elif 'boss life 0,' in l and alive: b = int(m[1])
if not b: a = None
print(f'== book {book} {n}: ' + ('route done' if 'the route is done' in play[-1] else 'STOPPED ' + play[-1][:120]), 'boss pictures', a, b)
if a is None: print([l[:110] for l in play[-8:]]); sys.exit()
v = []; cost = {}
for l in open(f'{R}/{n}_speed.txt'):
    m = re.match(r'(\d+) scene (\d+) cell (\S+) steps (\d+)\s*(.*)', l)
    if not m or not a + 60 <= int(m[1]) <= (b or 1 << 30): continue
    s = int(m[4]); v.append(s)
    for k, x in re.findall(r'(\w+) (\d+)', m[5]): cost.setdefault(k, []).append((int(x), s))
print('  steps a second:', ' '.join(map(str, v)))
if v:
    q = [sum(x >= 57 for x in v), sum(45 <= x < 57 for x in v), sum(30 <= x < 45 for x in v), sum(x < 30 for x in v)]
    print(f'  average {sum(v) / len(v):.1f}, lowest {min(v)};  57+: {100*q[0]//len(v)} %, 45-56: {100*q[1]//len(v)} %, 30-44: {100*q[2]//len(v)} %, under 30: {100*q[3]//len(v)} %')
    print('  lines a step:', ', '.join(f'{k} {sum(x * s for x, s in c) / max(1, sum(s for _, s in c)):.0f}' for k, c in sorted(cost.items(), key=lambda kc: -sum(x for x, _ in kc[1]))))
    if sum(v) / len(v) < float(os.getenv('LEAST', '50')): print('  SLOW')
