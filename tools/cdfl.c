/* Audio blocks of a CHD image ("cdfl": FLAC frames without a header, 16-bit stereo) and the image's CRC-16. Built and used by build_msu.py.
 * int cdfl(raw, size, out, samples): out = 2 * samples values; -> bytes used, or a negative number for an error */
#include <stdint.h>
#include <string.h>
typedef struct { const uint8_t *d; long n, p; } B;                      /* p in bits */
static uint32_t rd(B *b, int k) { uint32_t v = 0; while (k--) { long q = b->p >> 3; v = v << 1 | (q < b->n ? b->d[q] >> (7 - (b->p & 7)) & 1 : 0); b->p++; } return v; }
static int32_t rs(B *b, int k) { uint32_t v = rd(b, k); return k && v >> (k - 1) ? (int32_t)(v - (k < 32 ? 1u << k : 0)) : (int32_t)v; }
static int un(B *b) { int q = 0; while (b->p < b->n * 8 && !(b->d[b->p >> 3] >> (7 - (b->p & 7)) & 1)) { q++; b->p++; } b->p++; return q; }
uint16_t crc16(const uint8_t *p, long n, uint16_t c) { while (n--) { c ^= *p++ << 8; for (int i = 0; i < 8; i++) c = c & 0x8000 ? c << 1 ^ 0x1021 : c << 1; } return c; }
static int resid(B *b, int32_t *x, int n, int ord) {
  int m = rd(b, 2), po = rd(b, 4), w = m ? 5 : 4, i = ord; if (m > 1) return -1;
  for (int k = 0; k < 1 << po; k++) { int cnt = (n >> po) - (k ? 0 : ord), r = rd(b, w);
    if (cnt < 0 || i + cnt > n) return -1;
    if (r == (1 << w) - 1) { int raw = rd(b, 5); while (cnt--) x[i++] = rs(b, raw); }
    else while (cnt--) { uint32_t u = (uint32_t)un(b) << r | rd(b, r); x[i++] = (int32_t)(u >> 1) ^ -(int32_t)(u & 1); } }
  return i == n ? 0 : -1; }
static int sub(B *b, int32_t *x, int n, int bps) {
  static const int F[5][4] = {{0}, {1}, {2, -1}, {3, -3, 1}, {4, -6, 4, -1}};
  if (rd(b, 1)) return -1; int t = rd(b, 6), waste = rd(b, 1) ? un(b) + 1 : 0; bps -= waste;
  if (t == 0) { int32_t v = rs(b, bps); for (int i = 0; i < n; i++) x[i] = v; }
  else if (t == 1) for (int i = 0; i < n; i++) x[i] = rs(b, bps);
  else if (t >= 8 && t <= 12) { int o = t - 8; for (int i = 0; i < o; i++) x[i] = rs(b, bps); if (resid(b, x, n, o)) return -1;
    for (int i = o; i < n; i++) for (int k = 0; k < o; k++) x[i] += F[o][k] * x[i - 1 - k]; }
  else if (t >= 32) { int o = t - 31, c[32]; for (int i = 0; i < o; i++) x[i] = rs(b, bps); int prec = rd(b, 4) + 1, sh = rs(b, 5); if (prec > 15 || sh < 0) return -1;
    for (int i = 0; i < o; i++) c[i] = rs(b, prec); if (resid(b, x, n, o)) return -1;
    for (int i = o; i < n; i++) { int64_t s = 0; for (int k = 0; k < o; k++) s += (int64_t)c[k] * x[i - 1 - k]; x[i] += (int32_t)(s >> sh); } }
  else return -1;
  if (waste) for (int i = 0; i < n; i++) x[i] <<= waste;
  return 0; }
int cdfl(const uint8_t *raw, int size, int16_t *out, int samples) {
  static int32_t x[2][65536]; B b = {raw, size, 0}; int got = 0;
  while (got < samples) { if (rd(&b, 14) != 0x3FFE) return -1; rd(&b, 2); int bs = rd(&b, 4), sr = rd(&b, 4), ch = rd(&b, 4), n; rd(&b, 4);
    int f = rd(&b, 8), more = 0; while (f & 0x80 >> more) more++; for (int i = 1; i < more; i++) rd(&b, 8);
    if (bs == 0) return -2; n = bs == 1 ? 192 : bs < 6 ? 576 << (bs - 2) : bs == 6 ? (int)rd(&b, 8) + 1 : bs == 7 ? (int)rd(&b, 16) + 1 : 256 << (bs - 8);
    if (sr == 12) rd(&b, 8); else if (sr > 12) rd(&b, 16); rd(&b, 8);
    if ((ch != 1 && (ch < 8 || ch > 10)) || got + n > samples) return -3;
    if (sub(&b, x[0], n, 16 + (ch == 9)) || sub(&b, x[1], n, 16 + (ch == 8 || ch == 10))) return -4;
    b.p = (b.p + 7) & ~7L; rd(&b, 16);
    for (int i = 0; i < n; i++) { int32_t l = x[0][i], r = x[1][i]; if (ch == 8) r = l - r; else if (ch == 9) l += r; else if (ch == 10) { int32_t m = l << 1 | (r & 1); l = (m + r) >> 1; r = (m - r) >> 1; }
      out[2 * (got + i)] = l; out[2 * (got + i) + 1] = r; }
    got += n; }
  return (int)(b.p >> 3); }
