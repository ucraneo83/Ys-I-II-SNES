"""the looped pieces: from where in the track the excerpt's loop is cut (the excerpt in/tN.wav begins 2 s earlier), one loop (s), steps in it, where the first step lies after the cut (s). Measured from the recordings (grid.py)"""
import os
CUT = {3: (8.5, 60.932, 576, .070), 5: (17.5, 62.494, 416, .035), 4: (8.5, 40.0034, 384, .075), 6: (12.5, 79.3721, 576, .031), 7: (12.5, 69.8968, 540, .088), 17: (11.5, 34.5209, 384, .038), 18: (8.5, 128.1877, 1024, .013), 19: (21.5, 54.9816, 432, .076),
     8: (4., 83.3996, 640, .080), 9: (4., 91.4091, 640, .122), 10: (4., 60.5420, 464, .071), 11: (4., 63.0430, 576, .071), 12: (4., 66.9314, 576, .075), 13: (4., 56.3419, 512, .095), 14: (4., 88.3027, 832, .017), 15: (4., 81.0903, 752, .046),
     16: (4., 100.7589, 840, .025), 20: (4., 222.0362, 1836, .025)}          # the second line and on: Ys II
WHOLE = {4, 7, 17, 19, 8, 9, 10, 11, 12, 13, 14, 15, 16, 20} | {n for n in CUT if os.path.exists(f'in/t{n}l.wav')}          # (3 and 5: whole where join.py joined them, as make_drums.sh does; the first ones were solved for the loop alone). in/tN.wav is the piece from the track's beginning (join.py), as if cut at 2 s: the first step lies later by that much
P = {n: (2., L, st, ph + a - 2) if n in WHOLE else (a, L, st, ph) for n, (a, L, st, ph) in CUT.items()}
def grid(n): return P[n][1:]
