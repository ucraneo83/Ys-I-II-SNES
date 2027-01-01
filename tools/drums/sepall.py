# only the drums, piece after piece, goes on where it stopped; four threads, low priority, short pieces; stops if Windows runs out of memory
import ctypes, os, sys, threading, time, numpy as np, soundfile as sf; from pathlib import Path
os.environ['HF_HUB_OFFLINE'] = '1'; ctypes.windll.kernel32.SetPriorityClass(ctypes.windll.kernel32.GetCurrentProcess(), 0x4000)
class M(ctypes.Structure): _fields_ = [('l', ctypes.c_ulong), ('load', ctypes.c_ulong)] + [(k, ctypes.c_ulonglong) for k in ('tot', 'free', 'a', 'b', 'c', 'd', 'e')]
def free(): m = M(); m.l = ctypes.sizeof(m); ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(m)); return m.free / 2**30
low = [free()]
def watch():
    while True:
        f = free(); low[0] = min(low[0], f)
        if f < .8: print('STOPPED: only %.1f GB free' % f, flush=True); os._exit(3)
        time.sleep(1)
print('free %.1f GB' % free(), flush=True); threading.Thread(target=watch, daemon=True).start()
import torch; torch.set_num_threads(int(os.getenv('THREADS', '4')))
from demucs.pretrained import get_model; from demucs.apply import apply_model
m = get_model('htdemucs', repo=Path('meta')); t = time.time()
for n in sys.argv[1:]:
    if os.path.exists(f'sep/t{n}_drums.wav'): continue
    if free() < 1.5: print('waits: only %.1f GB free' % free(), flush=True); break
    x, sr = sf.read(f'in/t{n}.wav', dtype='float32', always_2d=True); assert sr == 44100; w = torch.from_numpy(x.T.copy()); r = w.mean(0); mu, sd = r.mean(), r.std()
    with torch.no_grad(): y = apply_model(m, ((w - mu) / sd)[None], device='cpu', shifts=1, split=True, overlap=.25, num_workers=0)[0] * sd + mu
    for k, s in list(zip(m.sources, y))[:1]: assert k == 'drums'; sf.write(f'sep/t{n}_{k}.wav', s.numpy().T, 44100, subtype='FLOAT'); print(n, k, 'level %.3f' % float(s.pow(2).mean().sqrt()))
    print(n, 'done after %.0f s, least free memory %.1f GB' % (time.time() - t, low[0]), flush=True)
