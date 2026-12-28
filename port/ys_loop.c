/* The original's memory at the start of every pass of the game's main loop ($80:49F6), to compare the translated logic with.
 *   ys_loop --frame --loop-from FRAME --loop-to FRAME --loop-out OUT ... (other options as pce_trace)
 * Without --loop-out it lists the scenes instead.
 * OUT: 65536 bytes CD RAM (at the first pass), then per pass: u32 video frame, 8192 bytes RAM */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "pce_trace.h"
static const char *g_out; static long g_from, g_to, g_frame; static FILE *g_f; static int g_n;
/* YS_CODE=FILE: which instructions of Ys I really run? One bit per address: bank $80, $81, $82, then bank $86 for each of 256 area files */
static const char *g_code; static unsigned char g_ran[259][1024]; static int g_ys1; static long g_checked = -1;
static void ran(Pce *p)
{
    if (g_checked != g_frame) {                      /* the program of Ys I is loaded? (its main loop; Ys II has another one) */
        g_checked = g_frame;
        g_ys1 = p->cpu.mpr[2] == 0x80 && pce_bus_read(p, (0x80u << 13) + 0x0FBD) == 0xA5 && pce_bus_read(p, (0x80u << 13) + 0x0FBE) == 0x1F && pce_bus_read(p, (0x80u << 13) + 0x0BCC) == 0x85 && pce_bus_read(p, (0x80u << 13) + 0x0BCD) == 0x00;
    }
    if (!g_ys1) return;
    unsigned pc = p->cpu.pc, k = pc >> 13, b = k == 2 || k == 3 ? p->cpu.mpr[k] : 0; int s = b == 0x80 ? 0 : b == 0x81 ? 1 : b == 0x82 ? 2 : b == 0x86 ? 3 + p->ram[0xE49] : -1;
    if (s >= 0) g_ran[s][(pc & 0x1FFF) >> 3] |= 1 << (pc & 7);
}
/* YS_HITS="10:74DE 1C:7087": when does code of an area run? (each at most every 60 frames; with the cell in $3A,$3B and $10,$11) */
static struct { unsigned file, pc; long last; } g_hit[32]; static int g_hits;
static void hit(Pce *p)
{
    if (p->cpu.mpr[3] != 0x86 || p->cpu.mpr[2] != 0x80) return;
    for (int i = 0; i < g_hits; i++) if (p->cpu.pc == g_hit[i].pc && p->ram[0xE49] == g_hit[i].file && g_frame >= g_hit[i].last) {
        g_hit[i].last = g_frame + 60; printf("frame %ld scene %d hit %02X:%04X cell %d,%d camera %d,%d data %02X%02X\n", g_frame, p->ram[0x6D], g_hit[i].file, g_hit[i].pc, (signed char)p->ram[0x3A], (signed char)p->ram[0x3B],
            p->ram[0x63] | p->ram[0x64] << 8, p->ram[0x65] | p->ram[0x66] << 8, p->ram[0x11], p->ram[0x10]); fflush(stdout); }
}
static void hook(Pce *p, int after)
{
    if (g_hits && !after) hit(p);
    if (g_code) { if (!after) ran(p); return; }
    if (!after && !g_out && p->cpu.pc == 0x52DB && (p->cpu.a & 8) && p->cpu.mpr[2] == 0x80) { printf("frame %ld scene %d stopped walker %02X\n", g_frame, p->ram[0x6D], p->ram[0x22]); fflush(stdout); }
    if (!after && !g_out && getenv("YS_TRIG") && g_frame >= atol(getenv("YS_TRIG")) && p->ram[0x6D] < 48) { static const struct { int pc; const char *n; } w[] = {{0x6FE3, "check"}, {0x6E9D, "control back (arrival)"}, {0x7485, "moved: begins"}, {0x74A3, "moved: ends"}, {0x7683, "step done"}, {0x773F, "blocked"}, {0x7720, "step begins"}, {0x6E9A, "arrival ends"}};
        for (int i = 0; i < 8; i++) if (p->cpu.pc == w[i].pc && p->cpu.mpr[3] == 0x81) { printf("%ld %s $25=%02X $7B=%02X cell %d,%d $82=%02X\n", g_frame, w[i].n, p->ram[0x25], p->ram[0x7B], p->ram[0x71], p->ram[0x73], p->ram[0x82]); fflush(stdout); } }
    if (after || p->cpu.pc != 0x49F6 || p->cpu.mpr[2] != 0x80) return;
    if (!g_out && getenv("YS_TASKS")) {        /* every address at which a task of Ys I ever starts or goes on: file, bank, address */
        static unsigned char seen[256][3][8192]; int f = p->ram[0xE49];
        for (int x = 0; x < 0x30; x++) if (p->ram[0x676 + x]) { int at = (x & 1 ? 0x6D5 : 0x6A6) + x, a = p->ram[at] | p->ram[at + 1] << 8, b = p->ram[0x706 + x], k = b == 0x86 ? 2 : b == 0x82; if (a < 0x4000 || a >= 0x8000 || b < 0x81 || b > 0x86) continue; unsigned char *q = &seen[k == 2 ? f : 0][k][(a - 0x4000) >> 3 & 0x1FFF]; if (!(*q >> (a & 7) & 1)) { *q |= 1 << (a & 7); printf("frame %ld scene %d file %02X task %02X:%04X\n", g_frame, p->ram[0x6D], f, b, a); fflush(stdout); } }
        return;
    }
    if (!g_out && getenv("YS_STORY")) {        /* the way through the story: scenes, story flags ($2ABF-$2AD2), what he carries ($2C71-$2C76), level; with his cell and life */
        static unsigned char o[8192]; static int on, last = -1; const unsigned char *r = p->ram; int s = r[0x6D]; char t[900]; int k = 0;
        if (s != last) { k += sprintf(t + k, " SCENE %d entry %d", s, r[0x6E]); last = s; }
        if (on) {
            for (int a = 0xABF; a <= 0xAD2; a++) if (r[a] != o[a] && k < 700) { if (r[a] & ~o[a]) k += sprintf(t + k, " 2%03X+%02X", a, r[a] & ~o[a]); if (o[a] & ~r[a]) k += sprintf(t + k, " 2%03X-%02X", a, o[a] & ~r[a]); }
            for (int a = 0xC71; a <= 0xC76; a++) if (r[a] != o[a] && k < 800) k += sprintf(t + k, " 2%03X=%02X", a, r[a]);
            if (r[0xC41] != o[0xC41]) k += sprintf(t + k, " level %d", r[0xC41]);
        }
        memcpy(o, r, 8192); on = 1;
        if (k) { t[k] = 0; printf("frame %ld scene %d cell %d,%d hp %d gold %d:%s\n", g_frame, s, r[0x71] | r[0x72] << 8, r[0x73] | r[0x74] << 8, r[0xC43], r[0xC4A] | r[0xC4B] << 8, t); fflush(stdout); }
        return;
    }
    if (!g_out && getenv("YS_WINDOWS")) { static int lw = -1; int w = p->ram[0x3E] ? p->ram[0x3F] | p->ram[0x40] << 8 | p->ram[0x41] << 16 | p->ram[0x42] << 24 : 0; if (w != lw && p->ram[0x6D] < 64) { printf("frame %ld scene %d windows %d box %d,%d %dx%d item %02X\n", g_frame, p->ram[0x6D], p->ram[0x3E], p->ram[0x3F], p->ram[0x40], p->ram[0x41], p->ram[0x42], p->ram[0xC75]); fflush(stdout); lw = w; } return; }
    if (!g_out) { static int last = -1; int s = p->ram[0x6D] | p->ram[0xE49] << 8; if (s != last) { printf("frame %ld scene %d file %02X\n", g_frame, s & 255, s >> 8); fflush(stdout); last = s; } return; }
    if (g_frame < g_from || g_frame >= g_to) return;
    if (!g_f) {
        if (!(g_f = fopen(g_out, "wb"))) exit(1);
        for (unsigned i = 0; i < 65536; i++) fputc(pce_bus_read(p, (0x80u << 13) + i), g_f);
    }
    uint32_t f = (uint32_t)g_frame; fwrite(&f, 4, 1, g_f); fwrite(p->ram, 1, 8192, g_f); g_n++;
}
static int arg(int c, char **v, int *i)
{
    if (strncmp(v[*i], "--loop-", 7)) return 0;
    if (*i + 1 >= c) return -1;
    const char *k = v[*i] + 7, *x = v[++*i];
    if (!strcmp(k, "out")) g_out = x; else if (!strcmp(k, "from")) g_from = atol(x); else if (!strcmp(k, "to")) g_to = atol(x); else return -1;
    return 1;
}
static int setup(TraceRun *r) { for (const char *h = getenv("YS_HITS"); h && *h && g_hits < 32; h += strcspn(h, " "), h += *h == ' ') if (sscanf(h, "%x:%x", &g_hit[g_hits].file, &g_hit[g_hits].pc) == 2) g_hits++; g_code = getenv("YS_CODE"); r->pce->on_instruction = hook; return 0; }
/* YS_POKES="FROM-TO:ADDR+BITS FROM-TO:ADDR-BITS ...": story flags set or taken away in the original, to see what it does then (addresses $2000-$3FFF, hex) */
static void frame(TraceRun *r, long f)
{
    g_frame = f;
    for (const char *h = getenv("YS_POKES"); h && *h; h += strcspn(h, " "), h += *h == ' ') { long a, z; unsigned at, v; char o; if (sscanf(h, "%ld-%ld:%x%c%x", &a, &z, &at, &o, &v) == 5 && f >= a && f <= z) { uint8_t *m = &r->pce->ram[at & 8191]; if (o == '+') *m |= v; else if (o == '-') *m &= ~v; else *m = v; } }
}
static int done(TraceRun *r, long n, const char *ppm) { (void)r; (void)n; (void)ppm; if (g_f) fclose(g_f); if (g_code) { FILE *f = fopen(g_code, "wb"); fwrite(g_ran, 1, sizeof g_ran, f); fclose(f); } fprintf(stderr, "%d passes\n", g_n); return 0; }
int main(int c, char **v)
{
    static const TraceExt e = {.name = "ys_loop", .help = "", .arg = arg, .setup = setup, .frame = frame, .done = done};
    return pce_trace_main(c, v, &e);
}
