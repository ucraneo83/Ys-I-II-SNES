/* lz IN OUT   the shortest way to write a file as copies and single bytes (tokens of film_pack.py): for every place the longest copy, then from the end the cheapest sequence.
   OUT: per token 3 numbers (32 bits): bytes as they are, length of the copy, how far back; the last one has no copy */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define WIN 60000          /* film.asm unpacks into the 64 KB of a bank, round and round: a copy may begin that far back, less its own length */
#define MAXL 4000
#define DEPTH 20000
int main(int c, char **v)
{
    FILE *f = fopen(v[1], "rb"); fseek(f, 0, SEEK_END); int n = ftell(f); rewind(f); unsigned char *d = malloc(n + 8); if (fread(d, 1, n, f) != (size_t)n) return 1; fclose(f);
    int *head = malloc(sizeof(int) << 16), *prev = malloc(sizeof(int) * (n + 1)), *len = calloc(n + 1, sizeof(int)), *off = calloc(n + 1, sizeof(int)); memset(head, 255, sizeof(int) << 16);
#define H(i) (((d[i] | d[i + 1] << 8 | d[i + 2] << 16 | (unsigned)d[i + 3] << 24) * 2654435761u) >> 16)
    for (int i = 0; i + 4 <= n; i++) { int h = H(i), j = head[h], k = 0; while (j >= 0 && i - j <= WIN && k++ < DEPTH) { if (d[j + len[i]] == d[i + len[i]]) { int l = 0; while (i + l < n && l < MAXL && d[j + l] == d[i + l]) l++; if (l > len[i] && l >= 4) { len[i] = l; off[i] = i - j; if (l == MAXL || i + l == n) break; } } j = prev[j]; } prev[i] = head[h]; head[h] = i; }
    /* cost[i * 16 + r]: the bytes from place i on, if r bytes that follow as they are wait already (15 = 15 or more: the 15th needs one byte more, and then every 255th, which counts in parts) */
    int *cost = calloc((size_t)(n + 1) * 16, sizeof(int)); unsigned short *copy = calloc(n + 1, 2); unsigned char *one = calloc((size_t)(n + 1), 2);
    for (int i = n - 1; i >= 0; i--) { int m = 1 << 30;
        for (int l = 4; l <= len[i]; l++) { int k = 256 * (3 + (l < 19 ? 0 : 1 + (l - 19) / 255)) + cost[(i + l) * 16]; if (k <= m) { m = k; copy[i] = l; } }
        for (int r = 0; r < 16; r++) { int k = 256 + (r == 14 ? 256 : r == 15 ? 1 : 0) + cost[(i + 1) * 16 + (r < 15 ? r + 1 : 15)]; if (k < m) one[i * 2 + (r >> 3)] |= 1 << (r & 7); cost[i * 16 + r] = k < m ? k : m; } }
    f = fopen(v[2], "wb"); int lit = 0; for (int i = 0; i < n;) { int r = lit < 15 ? lit : 15; if (one[i * 2 + (r >> 3)] >> (r & 7) & 1) { lit++; i++; continue; } int t[3] = {lit, copy[i], off[i]}; fwrite(t, 4, 3, f); lit = 0; i += copy[i]; } int t[3] = {lit, 0, 0}; fwrite(t, 4, 3, f); fclose(f); return 0;
}
