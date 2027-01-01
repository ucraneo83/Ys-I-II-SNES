# the beginnings, before the part that repeats: from 0 to 4 s into it, as in/tNi.wav. (The solved strokes of tN begin 2 s before the loop's place; so there are 6 s in which both are known)
import os, wave, numpy as np
A = {3: 8.5, 5: 17.5, 4: 8.5, 6: 12.5, 7: 12.5, 17: 11.5, 18: 8.5, 19: 21.5, **{n: 4. for n in (8, 9, 10, 11, 12, 13, 14, 15, 16, 20)}}; tot = 0
for n, a in A.items():
    x = np.fromfile(os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + f'/msu/ys-snes-{n}.pcm'), '<i2', offset=8, count=int((a + 4) * 44100) * 2).reshape(-1, 2); w = wave.open(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + f'/work/drums/in/t{n}i.wav', 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(44100); w.writeframes(x.tobytes()); w.close(); on = np.flatnonzero(np.abs(x).max(1) > 60)[0] / 44100; tot += a + 4; print(f'{n}: {a + 4:.1f} s, sounds from {on:.2f} s', end='; ')
print(f'\n{tot:.0f} s together')
