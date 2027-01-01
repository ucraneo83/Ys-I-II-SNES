# excerpts of the 17 looped pieces that are still to be separated: 2 s + one loop + 2 s, from where each surely repeats itself
import os, wave, numpy as np
H = os.path.expanduser(os.environ.get('YS_HOME', '~/ys') + ''); OUT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + '/work/drums/in'
one = {4: (8.5, 40.009), 6: (12.5, 79.375), 7: (12.5, 69.899), 17: (11.5, 34.524), 18: (8.5, 128.175), 19: (21.5, 54.982)}
two = {8: 83.406, 9: 91.409, 10: 60.547, 11: 63.054, 12: 66.942, 13: 56.354, 14: 88.315, 15: 81.099, 16: 100.763, 17: 34.524, 20: 222.057}
D2 = 'msu'; two.pop(17)          # one disc, one set of tracks; 17 is in both games
total = 0
for d, n, a, L, name in [('msu', n, a, L, n) for n, (a, L) in one.items()] + ([(D2, n, 4., L, n) for n, L in two.items()] if D2 else []):
    x = np.memmap(f'{H}/{d}/ys-snes-{n}.pcm', '<i2', 'r', offset=8); x = x[:len(x) // 2 * 2].reshape(-1, 2); i = int((a - 2) * 44100); y = np.array(x[i:i + int((L + 4) * 44100)]); w = wave.open(f'{OUT}/t{name}.wav', 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(44100); w.writeframes(y.tobytes()); w.close()
    e = 44100; k = int(L * 44100); z = np.array(x[i:i + k + 8 * e]).astype(float).mean(1); q = z[2 * e:5 * e]; r = z[2 * e + k - 2000:min(len(z), 5 * e + k + 2000)]; M = 1 << 19; c = np.fft.irfft(np.fft.rfft(r, M) * np.conj(np.fft.rfft(q, M)), M)[:4001]; g = int(c.argmax()); t = r[g:g + len(q)]; s = np.corrcoef(q[:len(t)], t)[0, 1]; total += len(y); print(name, f'{len(y) / 44100:.1f} s of {len(x) / 44100:.0f}, wanted {L + 4:.1f}; after one loop ({L + (g - 2000) / e:.3f} s) like the beginning {s:.2f}')
print(f'{total / 44100:.0f} s together')
