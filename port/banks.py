#!/usr/bin/env python3
"""List the program banks of an analysis: banks.py ANALYSIS.pickle"""
import pickle, sys
from collections import Counter
A = pickle.load(open(sys.argv[1], 'rb')); n = Counter(b for _, b, _ in A['code']); pages = {}
for pg, b, o in A['code']: pages.setdefault(b, Counter())[pg] += 1
for b in sorted(A['names']): print(f"{b:4X} real {A['real'][b]!s:>4} {n[b]:6} instructions  pages {dict(pages[b])}  {A['names'][b]}")
print('weak', len(A['weak']), 'modified', len(A['modified']), 'tables', len(A['tables']))
