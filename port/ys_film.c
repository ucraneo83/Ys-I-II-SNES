/* Records the original's cutscenes picture by picture: what the video chip has, as changes since the picture before. Its scenes are small programs that draw with tiles and sprites.
 *   YS_FILM="FROM TO OUT.bin" ys_film --frame [--input SESSION.txt --bram SESSION.brm] ys.cue TO x.ppm
 * YS_LOADS=NN (hex): the first program that the disc is asked for is this one instead: cutscenes that no session reaches
 * OUT.bin, little endian, per picture: u32 'PICT', u32 picture, u8 program on the disc, u8 VCE control, u16 width, u16 regs[20],
 *   u16 n, n * (u16 colour number, u16 value);  u16 n, n * (u16 place in the sprite table, u16 value);  u32 n, n runs * (u16 address, u16 count, count words of video memory);
 *   u16 n, n * (u16 line, u16 map column scroll, u16 map row, u16 control): lines where these change;  u8 CD track that was started (0 none), u8 0 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "pce_trace.h"
static long g_from, g_to; static FILE *g_f; static int g_prog, g_track; static uint16_t vram[0x8000], sat[0x100], col[512]; static int first = 1; static VdcLineLog g_log;
static void u16(int v) { fputc(v & 255, g_f); fputc(v >> 8 & 255, g_f); }
static void u32(unsigned v) { u16(v & 0xFFFF); u16(v >> 16); }
static void hook(Pce *p, int after)
{
    if (after || p->cpu.mpr[2] != 0x80) return;
    if (p->cpu.pc == 0x40E7) { static int done; const char *w = getenv("YS_LOADS"); if (w && !done) { p->cpu.a = (uint8_t)strtol(w, 0, 16); done = 1; } g_prog = p->cpu.a; }          /* YS_LOADS=2C: the first program asked for is this one */          /* the loader gets the number of the next program */
    if (p->cpu.pc == 0x4247) g_track = p->ram[0x100 + (uint8_t)(p->cpu.s + 1)];          /* PLA comes next: the track (after PHX, PHA, CLA) */
}
static void frame(TraceRun *r, long f)
{
    Pce *p = r->pce; Vdc *v = &p->vdc; int tr = g_track; g_track = 0;
    if (f == g_from - 60) p->on_instruction = hook;          /* (watching every instruction is slow: only from here on, unless YS_LOG is set) */
    if (f < g_from) { if (p->vdc.line_log) p->vdc.line_log->last_row = -1; if (tr) printf("picture %ld: track %d, program %02X\n", f, tr, g_prog); return; }
    VdcLineLog *l = v->line_log; int have = l && l->last_row >= 0;          /* no line at all: the chip was in its loading mode (burst), the whole picture is black */
    const uint16_t *V = v->vram, *S = v->sat;
    u32(0x54434950); u32((unsigned)f); fputc(g_prog, g_f); fputc(p->vce.control, g_f); u16(p->vce.frame_width); for (int i = 0; i < 20; i++) u16(v->reg[i]);
    int n = 0; for (int i = 0; i < 512; i++) n += first || col[i] != p->vce.color[i];
    u16(n); for (int i = 0; i < 512; i++) if (first || col[i] != p->vce.color[i]) { u16(i); u16(col[i] = p->vce.color[i]); }
    n = 0; for (int i = 0; i < 256; i++) n += first || sat[i] != S[i];
    u16(n); for (int i = 0; i < 256; i++) if (first || sat[i] != S[i]) { u16(i); u16(sat[i] = S[i]); }
    long at = ftell(g_f); int runs = 0; u32(0);
    for (int i = 0; i < 0x8000;) { if (!first && vram[i] == V[i]) { i++; continue; } int j = i, z = i; while (j < 0x8000 && j - z < 6 && j - i < 0x7000) { if (first || vram[j] != V[j]) z = j + 1; j++; } if (z <= i) z = i + 1; u16(i); u16(z - i); for (int k = i; k < z; k++) u16(vram[k] = V[k]); i = z; runs++; }
    long end = ftell(g_f); fseek(g_f, at, SEEK_SET); u32(runs); fseek(g_f, end, SEEK_SET);
    at = end; int c = 0; u16(0); int ox = -1, oy = -1, oc = -1;
    if (have) for (int y = 0; y < VCE_ACTIVE_LINES; y++) { VdcLineInfo *q = &l->row[y]; if (!q->valid) { if (oc != 0xFFFF) { u16(y); u16(0); u16(0); u16(0xFFFF); oc = 0xFFFF; c++; } continue; }
        int dy = (q->bgy - y) & 0x1FF; if (q->bxr != ox || dy != oy || q->cr != oc) { u16(y); u16(ox = q->bxr); u16(oy = dy); u16(oc = q->cr); c++; } }
    end = ftell(g_f); fseek(g_f, at, SEEK_SET); u16(c); fseek(g_f, end, SEEK_SET); if (l) l->last_row = -1;          /* else the next loading picture would have these lines */
    fputc(tr, g_f); fputc(0, g_f); first = 0;
    if (tr) printf("picture %ld: track %d, program %02X\n", f, tr, g_prog);
    if (f >= g_to) { fclose(g_f); exit(0); }
}
static int setup(TraceRun *r)
{
    char name[400]; if (!getenv("YS_FILM") || sscanf(getenv("YS_FILM"), "%ld %ld %399s", &g_from, &g_to, name) != 3) return 1;
    g_f = fopen(name, "wb"); if (g_from < 400 || getenv("YS_LOG")) r->pce->on_instruction = hook; if (!r->pce->vdc.line_log) r->pce->vdc.line_log = &g_log; return !g_f;
}
int main(int c, char **v) { static const TraceExt e = {.name = "ys_film", .help = "", .setup = setup, .frame = frame}; return pce_trace_main(c, v, &e); }
