"""separate.py NAME ...   the drums out of in/tNAME.wav -> sep/tNAME_drums.wav, by Demucs (model htdemucs; fetched once by Demucs itself, or from the folder YS_DEMUCS). THREADS: how many cores (4). Goes on where it stopped; always the same result
on the same computer (the shifts are drawn from a fixed start). Needs about 2 GB of memory"""
import os, random, sys, time, numpy as np, soundfile as sf; from pathlib import Path
todo = [n for n in sys.argv[1:] if not os.path.exists(f'sep/t{n}_drums.wav')]; os.makedirs('sep', exist_ok=True)
if not todo: sys.exit()
import torch; torch.set_num_threads(int(os.getenv('THREADS', '4')))
from demucs.pretrained import get_model; from demucs.apply import apply_model
m = get_model('htdemucs', **({'repo': Path(os.environ['YS_DEMUCS'])} if os.getenv('YS_DEMUCS') else {})); m.eval(); t = time.time()
for n in todo:
    random.seed(0); torch.manual_seed(0); x, sr = sf.read(f'in/t{n}.wav', dtype='float32', always_2d=True); assert sr == 44100; w = torch.from_numpy(x.T.copy()); r = w.mean(0); mu, sd = r.mean(), r.std()
    with torch.no_grad(): y = apply_model(m, ((w - mu) / sd)[None], device='cpu', shifts=1, split=True, overlap=.25, num_workers=0)[0][m.sources.index('drums')] * sd + mu
    sf.write(f'sep/t{n}.part.wav', y.numpy().T, 44100, subtype='FLOAT'); os.replace(f'sep/t{n}.part.wav', f'sep/t{n}_drums.wav'); print(f'  {n}: {len(x) / 44100:.0f} s of music separated, {time.time() - t:.0f} s so far', flush=True)
