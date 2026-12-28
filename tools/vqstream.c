/* vqstream.c   music and speech for the sound chip at 5 bytes a block of 16 values instead of 9: vqstream IN.s16 LOOP_BLOCK OUT [ROUNDS]
   A BRR block is a byte of range and filter and 16 steps of 4 bits. Here the steps come in groups of 4 from books of 256 groups that are learned from the piece: four books, and every block says in the two
   free bits of its first byte which one it uses (1.1 dB better than one book). Every group is chosen by what the sound chip will make of it: the arithmetic is the chip's own, so nothing drifts. Block 0 and
   LOOP_BLOCK (-1: none) do not look back (filter 0).
   OUT: 2142 bytes (per book the first bytes of the 256 groups, then the second bytes; filled up) = 14 chunks, then chunks of 153 bytes: 30 blocks of 5 bytes, 3 bytes empty. Prints the noise. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#define N 256
#define MU -.3f          /* what counts is the error plus three tenths of the one before: lows weigh more, so the noise lies high, where the chip's own filter takes most of it away (the music's treble is raised for that filter, build_stream.py): 7 dB less noise than the other way round */
#define BK 4               /* books */
static int qq[BK][4][N]; static int (*q)[N] = qq[0]; static float books[BK][N][4]; static float (*book)[4] = books[0]; static short *x; static long nb; static long loop; static unsigned char *S0; static float *tr; static long ntr; static double sums[BK][N][4], cnts[BK][N];
static inline int pr(int f, int a, int b) { switch (f) { case 1: return a + (-a >> 4); case 2: return 2 * a + (-3 * a >> 5) - b + (b >> 4); case 3: return 2 * a + (-13 * a >> 6) - b + (3 * b >> 4); } return 0; }
static inline int clip(int v) { return v > 16383 ? 16383 : v < -16384 ? -16384 : v; }
/* one group with every entry of the book: the best one, its error */
static int group(const short *t, int f, int sh, int *A, int *B, float *E, float *err)
{
    int a[N], b[N]; float e[N], l[N]; for (int c = 0; c < N; c++) { a[c] = *A; b[c] = *B; e[c] = 0; l[c] = *E; }
    for (int k = 0; k < 4; k++) { const int *Q = q[k]; int want = t[k];
#define STEP(P) for (int c = 0; c < N; c++) { int v = ((Q[c] << sh) >> 1) + (P); v = v > 16383 ? 16383 : v; v = v < -16384 ? -16384 : v; float d = (float)(want - v), w = d - MU * l[c]; l[c] = d; e[c] += w * w; b[c] = a[c]; a[c] = v; }
        switch (f) { case 0: STEP(0) break; case 1: STEP(a[c] + (-a[c] >> 4)) break; case 2: STEP(2 * a[c] + (-3 * a[c] >> 5) - b[c] + (b[c] >> 4)) break; default: STEP(2 * a[c] + (-13 * a[c] >> 6) - b[c] + (3 * b[c] >> 4)) } }
    int m = 0; for (int c = 1; c < N; c++) if (e[c] < e[m]) m = c;
    *A = a[m]; *B = b[m]; *E = l[m]; *err = e[m]; return m;
}
static double plain(void)          /* plain BRR: ranges, and what the steps should be */
{
    int a = 0, b = 0; double no = 0, po = 0; ntr = 0;
    for (long i = 0; i < nb; i++) { const short *t = x + i * 16; double best = 1e30; int ba = 0, bb = 0, bs = 0; float bw[16];
        for (int f = 0; f < 4; f++) { if (f && (i == 0 || i == loop)) break; for (int sh = 1; sh < 13; sh++) { int p = a, r = b; double e = 0; float w[16]; float st = (1 << sh) / 2.f;
            for (int k = 0; k < 16; k++) { int u = pr(f, p, r); w[k] = (t[k] - u) / st; int c = (int)lroundf(w[k]); c = c > 7 ? 7 : c < -8 ? -8 : c; int v = clip(((c << sh) >> 1) + u); e += (double)(t[k] - v) * (t[k] - v); if (e >= best) break; r = p; p = v; }
            if (e < best) { best = e; ba = p; bb = r; bs = sh; memcpy(bw, w, sizeof w); } } }
        a = ba; b = bb; S0[i] = bs; no += best; for (int k = 0; k < 16; k++) po += (double)t[k] * t[k];
        float wt = powf(2, bs > 3 ? bs - 3 : 0); for (int g = 0; g < 4; g++) { memcpy(tr + ntr * 5, bw + g * 4, 16); tr[ntr++ * 5 + 4] = wt; } }
    return 10 * log10(po / (no + 1));
}
static double coded(long from, long to, unsigned char *out, int learn)
{
    int a = 0, b = 0; float last = 0; double no = 0, po = 0;
    for (long i = from; i < to; i++) { const short *t = x + i * 16; float best = 1e30f, bl = 0; int ba = 0, bb = 0, bs = 0, bf = 0, bk = 0, bi[4] = {0};
        for (int z = 0; z < BK; z++) { q = qq[z]; for (int f = 0; f < 4; f++) { if (f && (i == 0 || i == loop || i == from)) break; for (int sh = S0[i] - 1; sh <= S0[i] + 1; sh++) { if (sh < 1 || sh > 12) continue; int p = a, r = b, id[4]; float e = 0, d, l = last; int g;
            for (g = 0; g < 4; g++) { id[g] = group(t + g * 4, f, sh, &p, &r, &l, &d); e += d; if (e >= best) break; }
            if (g == 4 && e < best) { best = e; ba = p; bb = r; bl = l; bs = sh; bf = f; bk = z; memcpy(bi, id, sizeof id); } } } }
        if (learn) { int p = a, r = b; double wt = pow(4, bs > 3 ? bs - 3 : 0); float st = (1 << bs) / 2.f;
            for (int g = 0; g < 4; g++) { cnts[bk][bi[g]] += wt; for (int k = 0; k < 4; k++) { int u = pr(bf, p, r); float w = (t[g * 4 + k] - u) / st; w = w > 8 ? 8 : w < -9 ? -9 : w; sums[bk][bi[g]][k] += w * wt; int v = clip(((qq[bk][k][bi[g]] << bs) >> 1) + u); r = p; p = v; } } }
        a = ba; b = bb; last = bl; no += best; for (int k = 0; k < 16; k++) { double z = t[k] - (k ? MU * t[k - 1] : 0); po += z * z; }
        if (out) { out[i * 5] = bs << 4 | bf << 2 | bk; for (int g = 0; g < 4; g++) out[i * 5 + 1 + g] = bi[g]; } }
    return 10 * log10(po / (no + 1));
}
static void rounded(void) { for (int z = 0; z < BK; z++) for (int c = 0; c < N; c++) for (int k = 0; k < 4; k++) { int v = (int)lroundf(books[z][c][k]); qq[z][k][c] = v > 7 ? 7 : v < -8 ? -8 : v; } }
int main(int c_, char **v)
{
    FILE *f = fopen(v[1], "rb"); fseek(f, 0, SEEK_END); nb = ftell(f) / 32; rewind(f); x = malloc(nb * 32 + 64); if (fread(x, 32, nb, f) != (size_t)nb || nb % 30) return 1; fclose(f); for (long i = 0; i < nb * 16; i++) x[i] = x[i] / 2;
    loop = atol(v[2]); int rounds = c_ > 4 ? atoi(v[4]) : 8; float sum[N][4], cnt[N]; S0 = malloc(nb); tr = malloc(nb * 4 * 20); double r0 = plain(); srand(1);
    for (int c = 0; c < N; c++) { long i = (long)((double)rand() / RAND_MAX * (ntr - 1)); for (int k = 0; k < 4; k++) book[c][k] = tr[i * 5 + k]; }
    for (int it = 0; it < 14; it++) { memset(sum, 0, sizeof sum); memset(cnt, 0, sizeof cnt); long st = ntr / 60000 + 1;
        for (long i = it % st; i < ntr; i += st) { float *t = tr + i * 5, be = 1e30f; int m = 0; for (int c = 0; c < N; c++) { float d = 0; for (int k = 0; k < 4; k++) { float z = t[k] - book[c][k]; d += z * z; } if (d < be) { be = d; m = c; } } cnt[m] += t[4]; for (int k = 0; k < 4; k++) sum[m][k] += t[k] * t[4]; }
        for (int c = 0; c < N; c++) { if (cnt[c] > 0) for (int k = 0; k < 4; k++) book[c][k] = sum[c][k] / cnt[c]; else { long i = (long)((double)rand() / RAND_MAX * (ntr - 1)); for (int k = 0; k < 4; k++) book[c][k] = tr[i * 5 + k]; } } }
    /* the other books begin as this one, spread out or drawn in; learning pulls them apart */
    for (int z = 1; z < BK; z++) for (int c = 0; c < N; c++) for (int k = 0; k < 4; k++) books[z][c][k] = book[c][k] * (z == 1 ? .6f : z == 2 ? 1.35f : 1.f) + (z == 3 ? (rand() % 200 - 100) / 100.f : 0);
    rounded(); long len = nb / 12 < 1500 ? nb / 12 : 1500;          /* learning: twelve stretches of the piece, spread over it */
    for (int it = 0; it < rounds && len > 8; it++) { memset(sums, 0, sizeof sums); memset(cnts, 0, sizeof cnts); for (int k = 0; k < 12; k++) { long a = k * (nb / 12); coded(a, a + len, 0, 1); }
        for (int z = 0; z < BK; z++) for (int c = 0; c < N; c++) if (cnts[z][c] > 0) for (int k = 0; k < 4; k++) books[z][c][k] = sums[z][c][k] / cnts[z][c]; else { int d = rand() % N; for (int k = 0; k < 4; k++) books[z][c][k] = books[z][d][k] + (rand() % 100 - 50) / 100.f; }          /* one that nobody uses: beside another */
        rounded(); }
    unsigned char *o = calloc(nb, 5), bk[2142] = {0}, pad[3] = {0}; double r1 = coded(0, nb, o, 0);
    f = fopen(v[3], "wb"); for (int z = 0; z < BK; z++) for (int c = 0; c < N; c++) { bk[z * 512 + c] = (qq[z][0][c] & 15) << 4 | (qq[z][1][c] & 15); bk[z * 512 + 256 + c] = (qq[z][2][c] & 15) << 4 | (qq[z][3][c] & 15); } fwrite(bk, 1, 2142, f); for (long i = 0; i < nb; i += 30) { fwrite(o + i * 5, 1, 150, f); fwrite(pad, 1, 3, f); } fclose(f); printf("%.1f %.1f\n", r0, r1); return 0;
}
