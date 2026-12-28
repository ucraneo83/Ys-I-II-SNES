/* What does every instruction of the game touch? Replays a recorded session and logs, for the program
 * and area code in CD RAM: how often each instruction ran, which banks and pages its data came from,
 * and where indirect jumps and "pushed" returns went. Read-only.
 *   ys_access --frame --access-out OUT ... (other options as pce_trace)
 * OUT: 'YSAC', then for each program signature seen: 4 bytes signature, 65536 x {u32 count, u32 mask}; jumps as text in OUT.jmp */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "pce_trace.h"
typedef struct { uint32_t n, mask; } Rec;
static const char *g_out; static Rec *g_prog[8]; static uint32_t g_sig[8]; static int g_nprog, g_cur = -1; static long g_frames[8];
typedef struct { uint32_t from, to, n; int prog; } Jmp; static Jmp *g_j; static int g_nj, g_last = -1; static uint32_t g_from;
static uint8_t g_mode[256];                         /* 1 (zp,X) 2 (zp),Y 3 (zp) 4 abs 5 abs,X 6 abs,Y 7 #,abs 8 #,abs,X 9 block */
static void modes(void)
{
    static const uint8_t ab[] = {0x0C,0x0D,0x0E,0x1C,0x2C,0x2D,0x2E,0x4D,0x4E,0x6D,0x6E,0x8C,0x8D,0x8E,0x9C,0xAC,0xAD,0xAE,0xCC,0xCD,0xCE,0xEC,0xED,0xEE};
    static const uint8_t ax[] = {0x1D,0x1E,0x3C,0x3D,0x3E,0x5D,0x5E,0x7D,0x7E,0x9D,0x9E,0xBC,0xBD,0xDD,0xDE,0xFD,0xFE};
    static const uint8_t ay[] = {0x19,0x39,0x59,0x79,0x99,0xB9,0xBE,0xD9,0xF9};
    for (int i = 0; i < 8; i++) g_mode[i << 5 | 0x01] = 1, g_mode[i << 5 | 0x11] = 2, g_mode[i << 5 | 0x12] = 3;
    for (unsigned i = 0; i < sizeof ab; i++) g_mode[ab[i]] = 4;
    for (unsigned i = 0; i < sizeof ax; i++) g_mode[ax[i]] = 5;
    for (unsigned i = 0; i < sizeof ay; i++) g_mode[ay[i]] = 6;
    g_mode[0x93] = 7; g_mode[0xB3] = 8; g_mode[0x73] = g_mode[0xC3] = g_mode[0xD3] = g_mode[0xE3] = g_mode[0xF3] = 9;
}
static uint32_t touch(Pce *p, unsigned a)
{
    unsigned pg = a >> 13 & 7, b = p->cpu.mpr[pg]; uint32_t m = 1u << (16 + pg);
    if (b >= 0xF8 && b <= 0xFB) { unsigned o = a & 0x1FFF; return m | (o < 0x100 ? 1 : o < 0x200 ? 2 : 4); }
    if (b == 0xFF) return m | 8;
    if (b >= 0x80 && b <= 0x87) return m | 0x10u << (b - 0x80);
    return m | 0x1000;
}
static void jump(uint32_t from, uint32_t to)
{
    for (int i = 0; i < g_nj; i++) if (g_j[i].from == from && g_j[i].to == to && g_j[i].prog == g_cur) { g_j[i].n++; return; }
    if (g_nj % 256 == 0) g_j = realloc(g_j, (g_nj + 256) * sizeof(Jmp));
    g_j[g_nj++] = (Jmp){from, to, 1, g_cur};
}
static void hook(Pce *p, int after)
{
    if (after || g_cur < 0) return;
    unsigned pc = p->cpu.pc, b = p->cpu.mpr[pc >> 13];
    uint32_t log = b << 16 | pc;
    if (g_last >= 0) { if (b >= 0x80 && b <= 0x87) { jump(g_from, log); } g_last = -1; }
    if (b < 0x80 || b > 0x87) return;
    uint32_t ph = (b - 0x80) << 13 | (pc & 0x1FFF); uint8_t c[7];
    for (int i = 0; i < 7; i++) { unsigned a = (pc + i) & 0xFFFF; unsigned k = p->cpu.mpr[a >> 13]; c[i] = k >= 0x80 && k <= 0x87 ? pce_bus_read(p, k << 13 | (a & 0x1FFF)) : 0; }
    Rec *r = &g_prog[g_cur][ph]; r->n++; r->mask |= 0x1000000u << (pc >> 13 & 7);
    unsigned w = c[1] | c[2] << 8, z; const uint8_t *m = p->ram;
    switch (g_mode[c[0]]) {
    case 1: z = (c[1] + p->cpu.x) & 0xFF; r->mask |= touch(p, m[z] | m[(z + 1) & 0xFF] << 8); break;
    case 2: r->mask |= touch(p, ((m[c[1]] | m[(c[1] + 1) & 0xFF] << 8) + p->cpu.y) & 0xFFFF); break;
    case 3: r->mask |= touch(p, m[c[1]] | m[(c[1] + 1) & 0xFF] << 8); break;
    case 4: r->mask |= touch(p, w); break;
    case 5: r->mask |= touch(p, (w + p->cpu.x) & 0xFFFF); break;
    case 6: r->mask |= touch(p, (w + p->cpu.y) & 0xFFFF); break;
    case 7: r->mask |= touch(p, c[2] | c[3] << 8); break;
    case 8: r->mask |= touch(p, ((c[2] | c[3] << 8) + p->cpu.x) & 0xFFFF); break;
    case 9: r->mask |= touch(p, w) | touch(p, c[3] | c[4] << 8); break;
    }
    if (c[0] == 0x6C || c[0] == 0x7C) g_last = c[0], g_from = log;
    else if (c[0] == 0x60) {                          /* a return that does not follow a call */
        unsigned s = p->cpu.s, t = ((m[0x100 | ((s + 1) & 0xFF)] | m[0x100 | ((s + 2) & 0xFF)] << 8) + 1) & 0xFFFF, q = (t - 3) & 0xFFFF, k = p->cpu.mpr[q >> 13];
        uint8_t j = k >= 0x80 && k <= 0x87 ? pce_bus_read(p, k << 13 | (q & 0x1FFF)) : 0x20;
        unsigned q2 = (t - 2) & 0xFFFF, k2 = p->cpu.mpr[q2 >> 13]; uint8_t j2 = k2 >= 0x80 && k2 <= 0x87 ? pce_bus_read(p, k2 << 13 | (q2 & 0x1FFF)) : 0x20;
        if (j != 0x20 && j2 != 0x44) g_last = 0x60, g_from = log;
    }
}
static int arg(int c, char **v, int *i)
{
    if (strcmp(v[*i], "--access-out")) return 0;
    if (*i + 1 >= c) return -1;
    g_out = v[++*i]; return 1;
}
static int setup(TraceRun *r) { modes(); r->pce->on_instruction = hook; return 0; }
static void frame(TraceRun *r, long f)
{
    Pce *p = r->pce; (void)f; uint32_t s = 0;         /* which program is loaded: four bytes of its code in bank $80 */
    for (int i = 0; i < 4; i++) s = s << 8 | pce_bus_read(p, 0x80u << 13 | (0x950 + i));
    for (int i = 0; i < 16; i++) s = s * 33 + pce_bus_read(p, 0x82u << 13 | (0x320 + i));
    for (g_cur = 0; g_cur < g_nprog && g_sig[g_cur] != s; g_cur++) ;
    if (g_cur == g_nprog) { if (g_nprog == 8) { g_cur = -1; return; } g_sig[g_nprog] = s; g_prog[g_nprog++] = calloc(65536, sizeof(Rec)); }
    g_frames[g_cur]++;
}
static int done(TraceRun *r, long n, const char *ppm)
{
    (void)r; (void)n; (void)ppm; FILE *f = fopen(g_out, "wb"); if (!f) return 1;
    fwrite("YSAC", 1, 4, f); fwrite(&g_nprog, 4, 1, f);
    for (int i = 0; i < g_nprog; i++) { fwrite(&g_sig[i], 4, 1, f); uint32_t k = (uint32_t)g_frames[i]; fwrite(&k, 4, 1, f); fwrite(g_prog[i], sizeof(Rec), 65536, f); }
    fclose(f); char t[600]; snprintf(t, sizeof t, "%s.jmp", g_out); f = fopen(t, "w");
    for (int i = 0; i < g_nj; i++) fprintf(f, "%d %06X %06X %u\n", g_j[i].prog, g_j[i].from, g_j[i].to, g_j[i].n);
    fclose(f); return 0;
}
int main(int c, char **v)
{
    static const TraceExt e = {.name = "ys_access", .help = "", .arg = arg, .setup = setup, .frame = frame, .done = done};
    return pce_trace_main(c, v, &e);
}
