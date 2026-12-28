/* stream IN.s16 LOOP_BLOCK OUT.brr   mono samples -> BRR for the streamed voice: 9 bytes per 16 samples. Blocks 0 and LOOP_BLOCK use no filter (nothing before them is known). No end flags: the sound chip's program sets them */
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <math.h>
int main(int n, char **v) { FILE *f = fopen(v[1], "rb"), *g = fopen(v[3], "wb"); long lb = atol(v[2]), blk = 0; int16_t x[16]; int a = 0, b = 0; double err = 0, pow_ = 0;
  while (fread(x, 2, 16, f) == 16) { double be = 1e30; int ba = 0, bb = 0; uint8_t bo[9];
    for (int fi = 0; fi < ((blk == 0 || blk == lb) ? 1 : 4); fi++) for (int s = 0; s < 13; s++) { int p1 = a, p2 = b; double e = 0; uint8_t o[9] = {(uint8_t)(s << 4 | fi << 2)};
      for (int i = 0; i < 16; i++) { int pr = fi == 0 ? 0 : fi == 1 ? p1 - (p1 >> 4) : fi == 2 ? 2 * p1 + (-3 * p1 >> 5) - p2 + (p2 >> 4) : 2 * p1 + (-13 * p1 >> 6) - p2 + (3 * p2 >> 4);
        double w = x[i] / 2.0; int q = (int)floor((w - pr) * 2 / (1 << s) + .5); if (q < -8) q = -8; if (q > 7) q = 7;
        int y = ((q * (1 << s)) >> 1) + pr; if (y < -16384 || y > 16383) { e = 1e30; break; }       /* (never lets the chip wrap around) */
        p2 = p1; p1 = y; o[1 + i / 2] |= (q & 15) << (i & 1 ? 0 : 4); e += (y - w) * (y - w); if (e > be) break; }
      if (e < be) { be = e; ba = p1; bb = p2; for (int i = 0; i < 9; i++) bo[i] = o[i]; } }
    a = ba; b = bb; err += be; for (int i = 0; i < 16; i++) pow_ += x[i] / 2.0 * (x[i] / 2.0); fwrite(bo, 1, 9, g); blk++; }
  printf("%ld %.1f\n", blk, 10 * log10(pow_ / (err + 1e-9))); return 0; }
