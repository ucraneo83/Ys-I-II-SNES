/* What the original's sound chip gets for one sound number, step by step of the console's sound driver.
 *   YS_SND="FRAME FIRST LAST MAXSTEPS" ys_snd --frame --input SESSION.txt [--bram ...] ys.cue FRAME+1 x.ppm
 * YS_AREA=FF: the area whose sounds are played (snd_areas.py). At this frame of a recorded session the game is copied (fork) once per number; it stops at its main loop,
 * the area's data and tables are put in, the number is started as psg_bios $0B does it, and the state of the six channels is written at each step until all is quiet or the driver is in a state it was in before (a loop).
 * OUT DIR/NN.txt: "step cycles" and per channel "on frequency(12) control pan noise wave(32 hex)", only channels that changed; A = which channels the number still holds; "end" or "loop N". */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/wait.h>
#include "pce_trace.h"
static long g_at, g_max; static int g_first, g_last, g_child, g_num; static FILE *g_f; static long g_step; static char g_old[6][128]; static int g_quiet;
static unsigned long long *g_seen; static long g_frame, g_ticks0;
static unsigned long long hash(Pce *p)
{
    unsigned long long h = 1469598103934665603ull;
    for (int a = 0x2D0; a < 0x616; a++) { if (a >= 0x2E3 && a < 0x2EB) continue; h = (h ^ p->ram[a]) * 1099511628211ull; }
    return h ? h : 1;
}
static void step(Pce *p)
{
    char t[160]; int on = 0;
    fprintf(g_f, "%ld %ld", g_step, g_frame - g_at);
    if (p->psg.lfo_control & 0x83 || p->psg.lfo_enabled) fprintf(g_f, " LFO %02X %02X", p->psg.lfo_control, p->psg.lfo_frequency);
    fprintf(g_f, " V%02X", p->psg.main_vol);
    for (int c = 0; c < 6; c++) {
        PsgChannel *q = &p->psg.ch[c]; int k = sprintf(t, "%d %d %02X %02X %02X ", q->control >> 7, q->frequency, q->control, q->amplitude, q->noise_control);
        for (int i = 0; i < 32; i++) k += sprintf(t + k, "%02X", q->wave_data[i]);
        if (strcmp(t, g_old[c])) { fprintf(g_f, " | %d: %s", c, t); strcpy(g_old[c], t); }
        on |= (p->ram[0x47C + c] | p->ram[0x607 + c] ? 1 : 0) << c;
    }
    fprintf(g_f, " A%02X\n", on);
    g_quiet = on ? 0 : g_quiet + 1;
    if (g_step > 3 && g_quiet > 8) { fprintf(g_f, "end\n"); fclose(g_f); _exit(0); }
    unsigned long long h = hash(p); if (g_step > 0) for (long i = g_step - 1; i > 0; i--) if (g_seen[i] == h && on) { fprintf(g_f, "loop %ld\n", i); fclose(g_f); _exit(0); }
    g_seen[g_step] = h; if (++g_step >= g_max) { fprintf(g_f, "max\n"); fclose(g_f); _exit(0); }
}
static unsigned char g_area[32768]; static int g_tab[6], g_play;
static void hook(Pce *p, int after)
{
    if (g_child && !g_play && !after && p->cpu.pc == 0x49F6 && p->cpu.mpr[2] == 0x80) {        /* the game's main loop: it stops here, only the interrupts go on */
        const int where[6] = {0x2D0, 0x2D2, 0x2D5, 0x2D7, 0x2D9, 0x2DB};
        pce_bus_write(p, (0x80u << 13) + 0x9F6, 0x80); pce_bus_write(p, (0x80u << 13) + 0x9F7, 0xFE);        /* BRA itself */
        for (int i = 0; i < 32768; i++) pce_bus_write(p, (0x83u << 13) + i, g_area[i]);
        for (int i = 0; i < 6; i++) { p->ram[where[i]] = g_tab[i]; p->ram[where[i] + 1] = g_tab[i] >> 8; }
        for (int c = 0; c < 6; c++) { p->ram[0x47C + c] = 0; p->ram[0x607 + c] = 0; p->psg.ch[c].control = 0; p->psg.ch[c].enabled = 0; p->psg.ch[c].noise_control = 0; p->psg.ch[c].noise_enabled = 0; }
        p->ram[0x2E1] = g_num; p->ram[0x2E2] = 0; p->ram[0xE7] &= 0x7F; g_play = 1; g_at = g_frame; return;
    }
    if (g_play && !after && p->cpu.pc == 0xE6E8) step(p);      /* the driver's next step begins: this is what the last one left */
    else if (!g_child && !after && p->cpu.pc == 0xE6E8) g_ticks0++;
}
static void frame(TraceRun *r, long f)
{
    Pce *p = r->pce; g_frame = f; if (g_child || f != g_at) return;
    printf("steps of the driver in %ld frames: %ld; 5E06 %02X 5CDE %02X mode %02X sync %02X\n", f, g_ticks0, pce_bus_read(p, (0x80u << 13) + 0x1E06), pce_bus_read(p, (0x80u << 13) + 0x1CDE), p->ram[0x2DF], p->ram[0x2DD]); fflush(stdout);
    int busy = 0, jobs = atoi(getenv("JOBS") ? getenv("JOBS") : "1");
    char tab[300]; int nums[64], count = 0; snprintf(tab, sizeof tab, "%s/areas/%s.tab", getenv("YS_SND_OUT"), getenv("YS_AREA")); FILE *q = fopen(tab, "r"); if (!q) exit(1);
    for (int i = 0; i < 6; i++) fscanf(q, "%x", &g_tab[i]); while (count < 64 && fscanf(q, "%x", &nums[count]) == 1) count++; fclose(q);
    snprintf(tab, sizeof tab, "%s/areas/%s.bin", getenv("YS_SND_OUT"), getenv("YS_AREA")); q = fopen(tab, "rb"); fread(g_area, 1, 32768, q); fclose(q);
    for (int j = 0; j < count; j++) { int n = nums[j]; if (n < g_first || n > g_last) continue; if (getenv("YS_ONLY")) { char w[8]; snprintf(w, sizeof w, "%02X", n); if (!strstr(getenv("YS_ONLY"), w)) continue; }
        if (busy >= jobs) { wait(NULL); busy--; }
        if (fork() == 0) {
            char name[300]; snprintf(name, sizeof name, "%s/%s_%02X.txt", getenv("YS_SND_OUT"), getenv("YS_AREA"), n); g_f = fopen(name, "w"); g_child = 1; g_num = n; g_seen = calloc(g_max + 1, 8);
            const unsigned at[] = {0x1E06, 0x1CDE, 0x1D04}; for (int i = 0; i < 3; i++) pce_bus_write(p, (0x80u << 13) + at[i], 0x60);       /* RTS */
            return;
        }
        busy++;
    }
    while (wait(NULL) > 0) ;
    exit(0);
}
static int setup(TraceRun *r) { if (!getenv("YS_SND") || sscanf(getenv("YS_SND"), "%ld %x %x %ld", &g_at, &g_first, &g_last, &g_max) != 4) return 1; r->pce->on_instruction = hook; return 0; }
int main(int c, char **v) { static const TraceExt e = {.name = "ys_snd", .help = "", .setup = setup, .frame = frame}; return pce_trace_main(c, v, &e); }
