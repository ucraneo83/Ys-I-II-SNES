#!/usr/bin/env python3
"""msu_films.py ROM VARS PACK_DIR NAME WORK_DIR   (YS_BOOK=1|2) the optional soundtrack in the cutscenes, in Snes9x: every cutscene is played, and its pieces have to come from their files, in stereo and as long after the command as from the
cartridge (a quarter of a second). Compared with the CD's own tracks (~/ys/msu), so that a file with a wrong beginning is noticed. All other files are played in the opening's place"""
import os
src0 = open(os.path.dirname(os.path.abspath(__file__)) + '/msu_check.py').read(); exec(src0[:src0.index("say('the game sees the MSU-1'")])
PACK = (pack, name); pack, name = os.path.join(os.environ.get('YS_HOME', os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + '')), 'msu'), 'ys-snes'
def hear(t, n):          # called when the piece has just been asked for
    run(60); sound.clear(); run(60 * 8); s = np.concatenate(sound).reshape(-1, 2).astype(float); a = alike(s, n); lead = 60 / 60.1 - a[1]; file = ram[0x1B7B] != 1
    say(f'{t}, piece {n} from the {"file" if file else "cartridge"}', file and a[0] > .8 and a[2] > .02 and abs(lead - .25) < .12, f', like the CD {a[0]:.2f}, begins {lead:.2f} s after the command, sides differ {a[2]:.2f}')
for film, stage, pieces in {1: [('opening', 0, [21]), ('beginning', 1, [22]), ('ending', 2, [28, 23])], 2: [('opening', 0, [21]), ('Lilia', 1, [24]), ('ending', 2, [26]), ('names', 3, [27])]}[BOOK]:
    core.retro_reset()
    for _ in range(30): ram[0x1FFF0], ram[0x1FFF1], ram[0x1FFF2] = 0x59, 0x53, stage; run(1)
    for n in pieces:
        for w in range(6000):
            if ram[0x1B53] & 0x7F == n and ram[0x1B7D]: break
            run(1)
        else: say(f'{film}, piece {n}', False, ', never asked for'); break
        hear(film, n)
# the others: each file stands in for the opening's (21), so that the game's own code starts it (a number cannot be asked for from outside: the game writes it to the MSU-1 itself)
cd = (pack, name); done = {1: [21, 22, 23, 28], 2: [21, 24, 26, 27]}[BOOK]; seat = f'{work}/{PACK[1]}-21.pcm'; mark[0] = 0
for n in sorted(int(f.rsplit('-', 1)[1][:-4]) for f in glob.glob(f'{glob.escape(PACK[0])}/{glob.escape(PACK[1])}-*.pcm')):
    if n in done: continue
    os.remove(seat); os.symlink(os.path.abspath(f'{PACK[0]}/{PACK[1]}-{n}.pcm'), seat); core.retro_reset()
    for _ in range(30): ram[0x1FFF0] = ram[0x1FFF1] = ram[0x1FFF2] = ram[0x1B53] = 0; run(1)
    for w in range(3000):
        if ram[0x1B53] & 0x7F == 21 and ram[0x1B7D]: break
        run(1)
    if n == 25: hear('in the opening\'s place', n); continue          # (it belongs to a cutscene and has the lead of those)
    run(60); sound.clear(); run(60 * 5); s = np.concatenate(sound).reshape(-1, 2).astype(float); pack, name = PACK; a = alike(s, n); pack, name = cd; file = ram[0x1B7B] != 1
    say(f'in the opening\'s place, piece {n} from the {"file" if file else "cartridge"}', file and a[0] > .8 and .8 < a[1] < 1.2, f', like the file {a[0]:.2f}, at {a[1]:.2f} s, sides differ {a[2]:.2f}')
print(f'{bad} wrong'); sys.exit(bad > 0)
