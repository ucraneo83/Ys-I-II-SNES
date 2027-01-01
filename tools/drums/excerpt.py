"""excerpt.py PIECE ...   a looped piece of the CD (~/ys/msu, build_msu.py) as two recordings for the separation: in/tNi.wav from the beginning to 4 s into the loop, in/tNl.wav one loop from 2 s before to 2 s behind it. join.py puts them together again"""
import os, sys, wave, numpy as np; from pieces import CUT
os.makedirs('in', exist_ok=True)
for n in map(int, sys.argv[1:]):
    a, L = CUT[n][:2]; x = np.fromfile(os.path.join(os.path.expanduser(os.environ.get('YS_HOME', '~/ys')), f'msu/ys-snes-{n}.pcm'), '<i2', offset=8); x = x[:len(x) // 2 * 2].reshape(-1, 2); i = int((a - 2) * 44100)
    for name, y in (('i', x[:int((a + 4) * 44100)]), ('l', x[i:i + int((L + 4) * 44100)])):
        w = wave.open(f'in/t{n}{name}.wav', 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(44100); w.writeframes(y.tobytes()); w.close()
    print(f'piece {n}: {a + 4:.1f} and {L + 4:.1f} s')
