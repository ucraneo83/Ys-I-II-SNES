#!/usr/bin/env python3
"""caught.py OLD NEW [FILE ...]   between two commits: old jumps to a + or - that now land on a line that was added later. That is how every start with an MSU-1 crashed from 2026-12-31 on (SongGo): a new + between a jump and its own.
Each hit has to be looked at: is that where the jump was meant to go?"""
import re, subprocess, sys
git = lambda *a: subprocess.run(['git', *a], capture_output=True, text=True, encoding='utf-8').stdout
old, neu = sys.argv[1:3]; files = sys.argv[3:] or [f for f in git('ls-tree', '-r', '--name-only', neu, 'src').split() if f.endswith(('.asm', '.spc'))]; n = 0
for f in files:
    new = set(); [new.update(range(int(m[1]), int(m[1]) + int(m[2] or 1))) for m in re.finditer(r'(?m)^@@ -\S+ \+(\d+)(?:,(\d+))? @@', git('diff', '-U0', old, neu, '--', f))]; L = git('show', f'{neu}:{f}').split('\n')
    for i, l in enumerate(L, 1):
        m = re.match(r'\s+(?:b\w\w|jmp)\s+(?:[\w.$]+,\s*)?([+-]+)\s*(;|$)', l)
        if not m or i in new: continue
        step = 1 if m[1][0] == '+' else -1; j = i + step
        while 0 < j <= len(L) and not re.match(re.escape(m[1]) + r'(\s|$)', L[j - 1]): j += step
        if j in new: n += 1; print(f'{f}:{i}: {l.split(";")[0].strip()}  ->  {j}: {L[j - 1].strip()[:80]}')
print(n, 'old jumps land on a new line'); sys.exit(0)
