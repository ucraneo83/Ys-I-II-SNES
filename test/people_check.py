#!/usr/bin/env python3
"""people_check.py [PLACES.txt LOGIC.json]   Ys II: is every routine that a scene's people and places lead to translated - how somebody moves, what he says when spoken to, what a place does - whether a player or a recording ever got there or not?
(PLACES: port/places2.py, all 48 scenes with every person, in every state of the story.) The translator follows the code behind each of them with all its branches, so one that is there is whole. Exit 1 if one is missing"""
import json, os, re, sys; from collections import Counter
H = os.path.expanduser(os.environ.get('YS_HOME', '~/ys')); P, L = sys.argv[1:3] if len(sys.argv) > 2 else (H + '/ii/story/places.txt', H + '/ii/build/logic.json')
have = set(json.load(open(L))['labels']); own = {f'{m[1]}:{m[2]}' for m in re.finditer(r'(?m)^(\w+):(\w{4}) (?:native|task)', open(os.path.dirname(os.path.abspath(__file__)) + '/../port/hooks2.txt').read())}; area = scene = None;          # own: written anew for the SNES
n = Counter(); bad = []; scenes = set()
for l in open(P):
    if m := re.match(r'=== scene (\d+) \(area (\w\w)\)', l): scene, area = int(m[1]), m[2]; scenes.add(scene); continue
    want = []
    if m := re.match(r'  actor (\d+) (\w\w):(\w{4})', l): want.append(('person', f'A{area}' if m[2] == '86' else m[2], m[3]))
    elif m := re.match(r'  place (\d+) \S+ \S+ (?:\S+ )?(\w{4}):', l): want.append(('place', f'A{area}', m[2]))
    want += [('talk', f'A{area}', t) for t in re.findall(r'TALK (\w{4}):', l)]
    for k, s, a in want:
        if int(a, 16) < 0x6000: s = '80'          # the resident program
        n[k] += 1
        if f'{s}:{a}' not in have | own: bad.append(f'scene {scene}, {k} {s}:{a}: {l.strip()[:90]}')
print(f'{len(scenes)} scenes: {n["person"]} people and things, {n["talk"]} of them with something to say, {n["place"]} places; not translated: {len(bad)}'); print('\n'.join(bad[:40])); sys.exit(bool(bad) or len(scenes) < 48)
