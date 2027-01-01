"""music_check.py LOG STREAM.INC   (from run_music.sh) every change of scene, also within an area (field and village: the maintainer found that these were left out). The same piece goes on without a gap; for another one the old one is silent at once and the new one begins from its beginning; no two lie over each other"""
import re, sys
import numpy as np
L = np.loadtxt(sys.argv[1], dtype=int, ndmin=2); f, area, last, trk, cnt, adr, bk, son, out, now, act, scene = L.T; N = len(L); now = np.where(now == 48, 0, now)          # (48: piece 0 of the sound chip = silence, after the last boss of Ys II) now: the piece the game wants (from 48 on the sound chip's own); act: tracks of the chip's own music
S = open(sys.argv[2]).read().split('STRTAB:')[1]; T = {int(n): (int(b), int(a), int(c)) for n, b, a, c in re.findall(r'\.db (\d+), \d+, 0\s+\.dw (\d+), (\d+), (\d+)', S)}          # number: bank, address, chunks
loud = np.abs(np.where(out > 127, out - 256, out)); disc = np.array([loud[max(0, i - 4):i + 1].max() > 1 for i in range(N)]); chip = act > 0
name = lambda n: 'nothing' if not n else f'piece {n}' if n < 48 else f"the chip's music {n - 48}"
ROOM = () if 3 in T else (56, 60)          # Ys II: the music of rooms behind stairs within a scene (the priests', the ice caves'): in and out counts as a change, too
ch = [i for i in range(1, N) if i > 200 and ((area[i], scene[i]) != (area[i - 1], scene[i - 1]) or now[i] in ROOM and 0 < now[i - 1] < 48 or now[i - 1] in ROOM and 0 < now[i] < 48)]; bad = 0; kinds = set(); print(N, 'pictures,', len(ch), 'changes of scene')
for i, e in zip(ch, ch[1:] + [N]):
    old = now[i - 1]; e = min(e, i + 1500); say = []
    j = next((k for k in range(i, e) if now[k] and (now[k] != old or last[k] == now[k])), None); j2 = next((k for k in range(i, min(e, i + 300)) if now[k] and now[k] != old), None); same = j2 is None and now[min(e - 1, i + 200)] == old and old; j = j2 if j2 is not None else i
    new = old if same else now[j] if j2 is not None else 0
    if same:
        kinds.add('same'); w = range(i, min(e, i + 200))
        if new < 48:
            if any(cnt[k] > cnt[k - 1] + 30 and cnt[k] >= T[new][2] - 25 and cnt[k - 1] > 30 for k in w): say.append('BEGINS AGAIN')
            q = max((len(r) for r in ''.join('x' if disc[k] else '.' for k in w).split('x')), default=0)
            if q > 30: say.append(f'a gap of {q} pictures')
        elif not all(chip[k] for k in w): say.append('stops')
    else:
        k0 = j + 14; w = range(k0, min(e, k0 + 300)); w = [k for k in w if now[k] == new]
        if new == 0:
            kinds.add('none'); w = range(i + 150, min(e, i + 500)); v = sum(disc[k] or chip[k] for k in w); say += [f'music goes on for {v} pictures'] if v else []
        elif new < 48:
            kinds.add('disc'); v = sum(chip[k] for k in w); say += [f"the chip's music lies over it for {v} pictures"] if v > 3 else []
            b0 = next((k for k in range(j, min(e, j + 150)) if cnt[k] >= T[new][2] - 25 and trk[k] == new and (bk[k], adr[k]) >= T[new][:2]), None); v = sum(disc[k] for k in range(j + 14, b0 if b0 is not None else min(e, j + 150))); say += [f'the old piece goes on for {v} pictures'] if v else []          # (in Ys II the area's sounds are loaded in between)
            if b0 is None and e - j > 150: say.append(f'does not begin from its beginning ({cnt[min(e - 1, j + 30)]} of {T[new][2]} chunks left)')
            if len(w) >= 240 and not any(disc[k] for k in w): say.append('is not heard')          # (piece 6 of Ys I begins very softly)
        else:
            kinds.add('chip'); v = sum(disc[k] and trk[k] & 127 < 96 for k in w)          # (96 and up: somebody speaks, as in the house on the mountain path)
            say += [f'the piece of the disc lies over it for {v} pictures'] if v else []
            if len(w) > 150 and not any(chip[k] for k in w): say.append('is not heard')
    bad += len(say); print(f'  picture {f[i]}, scene {scene[i - 1]} -> {scene[i]}{" (another area)" if area[i] != area[i - 1] else " (a room behind stairs)" if scene[i] == scene[i - 1] else ""}: {name(old)} -> {"the same, goes on" if same else name(new)}', '| WRONG: ' + ', '.join(say) if say else '| right')
print('music at a change of scene:', 'WRONG' if bad else 'NOTHING TESTED, no change of scene' if not ch else 'RIGHT, kinds seen: ' + ' '.join(sorted(kinds)))
