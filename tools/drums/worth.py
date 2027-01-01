"""worth.py   for each separated piece: is there anything to win? level of the drums against the piece, and of the piece's sound above 5.5 kHz (which the compression loses) the part that is drums"""
import glob, re, numpy as np, soundfile as sf, scipy.signal as ss
db = lambda a, b: 10 * np.log10((a ** 2).mean() / ((b ** 2).mean() + 1e-20) + 1e-12)
for n in sorted(int(re.search(r't(\d+)_drums.wav', f.replace('\\', '/')).group(1)) for f in glob.glob('sep/t*_drums.wav') if re.search(r't\d+_drums', f)):
    d, SR = sf.read(f'sep/t{n}_drums.wav', dtype='float32'); x = sf.read(f'in/t{n}.wav', dtype='float32')[0]; d, x = d.mean(1), x.mean(1); m = min(len(d), len(x)); d, x = d[:m], x[:m]; hp = ss.butter(6, 5500 / (SR / 2), 'high', output='sos'); D, X = ss.sosfiltfilt(hp, d), ss.sosfiltfilt(hp, x); s = max(0, float((D * X).sum() / (X * X).sum()))
    print(f'{n:3}: drums {db(d, x):6.1f} dB against the piece; above 5.5 kHz the piece has {db(X, x):6.1f} dB of itself, {100 * s:3.0f} % of that is drums')
