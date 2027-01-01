# hatsame.py PIECE   are the hi-hats the same sound each time? waves above 5 kHz laid over each other (from the whole recording), grouped by likeness
import sys, numpy as np, soundfile as sf, scipy.signal as ss; from pieces import grid; N = int(sys.argv[1]); L_, ST, PH = grid(N); mx, SR = sf.read(f'in/t{N}.wav', dtype='float32'); hp = ss.butter(4, 5000 / (SR / 2), 'high', output='sos')
import scipy.fft as sf_
for src, y in (('left+right', mx.mean(1)),):
    M = ss.sosfiltfilt(hp, y); F = np.load(f'hat{N}.npy'); p = F[:, 0].astype(int); K = int(.045 * SR); G = 4096; pre = 260; W = np.stack([M[q - pre:q - pre + K] * np.hanning(2 * K)[K // 4:K // 4 + K] if q - pre + K < len(M) else np.zeros(K) for q in p]); Q = sf_.rfft(W.astype(np.float32), G); Q /= np.linalg.norm(Q, axis=1, keepdims=True) + 1e-9; n = len(p); R = np.zeros((n, n), np.float32); LG = np.zeros((n, n), np.int16)
    for j in range(n): c = sf_.irfft(Q * np.conj(Q[j]), G, workers=3) * G / 2; c = np.concatenate([c[:, -300:], c[:, :301]], 1); R[j] = c.max(1); LG[j] = c.argmax(1) - 300
    np.fill_diagonal(R, 0); isn, ibd = F[:, 6] > 0, F[:, 7] > 0; al = ~isn & ~ibd
    print(src, '| best partner of a stroke: with the bass drum %.2f, alone %.2f, with the snare %.2f; pairs alike > .7: %d' % (np.median(R[ibd].max(1)), np.median(R[al].max(1)), np.median(R[isn].max(1)), (np.triu(R) > .7).sum()))
    free = np.ones(n, bool); gr = []
    while len(gr) < 8:
        c = ((R > .6) & free).sum(1) * free; j = int(c.argmax())
        if c[j] < 6: break
        m = (R[j] > .6) & free; m[j] = True; gr.append(m); free &= ~m; b = np.round((p[m] / SR - 2 - PH) / (L_ / ST)).astype(int) % 16; print('   group', len(gr), ':', m.sum(), 'strokes, of them snare', int((m & isn).sum()), 'bass drum', int((m & ibd).sum()), '| by sixteenth', np.bincount(b, minlength=16).tolist(), '| strength', np.percentile(F[m, 1], [10, 50, 90]).round(3).tolist())
    if src == 'left+right': np.savez(f'hatgr{N}.npz', R=R, LG=LG, gr=np.array(gr))
