/* wsload.c - write-streaming interference load.
 * Single thread, pinned to one core; streams stores, one 8-byte word per 64-byte cache line, through a
 * buffer larger than the last-level cache; duty cycle w realized as busy/idle intervals inside a fixed
 * period; prints the achieved duty and write bandwidth.
 *
 * usage: wsload <core> <duty_percent 0..100> [buf_MB=32] [period_us=1000] [seconds=10] [idle=spin|sleep]
 *
 * Linux  : gcc -O2 -o wsload wsload.c
 * Windows: gcc -O2 -o wsload.exe wsload.c        (MinGW-w64)   or   cl /O2 wsload.c   (MSVC)
 *          Windows path uses SetThreadAffinityMask, QueryPerformanceCounter, _aligned_malloc; idle=spin is
 *          the only accurate idle mode there (Sleep() granularity is 1-15.6 ms).
 * Bandwidth reported = (cache lines written x 64 B) / time.  Each line store also causes a read-for-
 * ownership, so DRAM traffic is about twice the reported write bandwidth.
 */
#ifndef _WIN32
#define _GNU_SOURCE
#endif
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#ifdef _WIN32
#include <windows.h>
#include <malloc.h>
#else
#include <sched.h>
#include <time.h>
#include <unistd.h>
#include <signal.h>
#endif

static volatile int g_stop = 0;            /* set by Ctrl-C / SIGTERM: stop early and still print stats */
#ifdef _WIN32
static BOOL WINAPI on_ctrl(DWORD type) { (void)type; g_stop = 1; return TRUE; }
#else
static void on_sig(int s) { (void)s; g_stop = 1; }
#endif

#define LINE 64
#define CHUNK 64            /* lines written between clock reads (4 KiB) */

static double now_s(void) {
#ifdef _WIN32
    static LARGE_INTEGER f = {0};
    LARGE_INTEGER c;
    if (f.QuadPart == 0) QueryPerformanceFrequency(&f);
    QueryPerformanceCounter(&c);
    return (double)c.QuadPart / (double)f.QuadPart;
#else
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (double)ts.tv_sec + 1e-9 * (double)ts.tv_nsec;
#endif
}

static int pin_to_core(int core) {
#ifdef _WIN32
    DWORD_PTR mask = ((DWORD_PTR)1) << core;           /* logical processor in group 0 */
    return SetThreadAffinityMask(GetCurrentThread(), mask) == 0 ? -1 : 0;
#else
    cpu_set_t s;
    CPU_ZERO(&s);
    CPU_SET(core, &s);
    return sched_setaffinity(0, sizeof s, &s);
#endif
}

static void *alloc_aligned(size_t bytes) {
#ifdef _WIN32
    return _aligned_malloc(bytes, LINE);
#else
    void *p = NULL;
    return posix_memalign(&p, LINE, bytes) == 0 ? p : NULL;
#endif
}

static void free_aligned(void *p) {
#ifdef _WIN32
    _aligned_free(p);
#else
    free(p);
#endif
}

static inline void cpu_relax(void) {
#ifdef _WIN32
    YieldProcessor();
#elif defined(__x86_64__) || defined(__i386__)
    __asm__ __volatile__("pause");
#endif
}

static void idle_until(double t, int spin) {
    if (spin) {
        while (now_s() < t && !g_stop) cpu_relax();
        return;
    }
#ifdef _WIN32
    double d = t - now_s();
    if (d > 0.002) Sleep((DWORD)((d - 0.001) * 1000.0));
    while (now_s() < t) cpu_relax();
#else
    double d = t - now_s();
    if (d > 0) {
        struct timespec ts;
        ts.tv_sec = (time_t)d;
        ts.tv_nsec = (long)((d - (double)ts.tv_sec) * 1e9);
        nanosleep(&ts, NULL);
    }
#endif
}

int main(int argc, char **argv) {
    if (argc < 3) {
        fprintf(stderr, "usage: %s <core> <duty_percent> [buf_MB=32] [period_us=1000] [seconds=10] [idle=spin|sleep]\n", argv[0]);
        return 2;
    }
    int core = atoi(argv[1]);
    double duty = atof(argv[2]) / 100.0;
    size_t mb = argc > 3 ? (size_t)atol(argv[3]) : 32;
    double period = (argc > 4 ? atof(argv[4]) : 1000.0) * 1e-6;
    double seconds = argc > 5 ? atof(argv[5]) : 10.0;
    int spin = !(argc > 6 && strcmp(argv[6], "sleep") == 0);
    if (duty < 0) duty = 0;
    if (duty > 1) duty = 1;

    if (pin_to_core(core) != 0) { fprintf(stderr, "pinning to core %d failed\n", core); return 1; }
#ifdef _WIN32
    SetConsoleCtrlHandler(on_ctrl, TRUE);
#else
    signal(SIGINT, on_sig);
    signal(SIGTERM, on_sig);
#endif
    size_t bytes = mb << 20, nlines = bytes / LINE;
    volatile uint64_t *buf = (volatile uint64_t *)alloc_aligned(bytes);
    if (!buf) { fprintf(stderr, "allocation of %.0f MB failed\n", (double)mb); return 1; }
    memset((void *)buf, 0, bytes);                      /* pre-fault every page before timing */

    size_t idx = 0;
    uint64_t val = 1, lines = 0;
    double busy_time = 0.0;
    double t_start = now_s(), t_end = t_start + seconds, next = t_start;
    while (next < t_end && !g_stop) {
        double busy_end = next + duty * period;
        if (duty > 0) {
            double tb = now_s();
            while (now_s() < busy_end && !g_stop) {
                for (int c = 0; c < CHUNK; c++) {
                    buf[idx * (LINE / sizeof(uint64_t))] = val++;
                    if (++idx == nlines) idx = 0;
                }
                lines += CHUNK;
            }
            busy_time += now_s() - tb;
        }
        next += period;
        if (duty < 1.0) idle_until(next, spin);
    }
    double total = now_s() - t_start;
    /* counts printed as doubles: the legacy msvcrt printf used by some MinGW builds mishandles %zu/%llu */
    printf("wsload core=%d duty_set=%.0f%% buf_MB=%.0f period_us=%.0f idle=%s seconds=%.3f lines=%.0f "
           "achieved_duty=%.4f avg_write_BW_GBps=%.3f busy_write_BW_GBps=%.3f\n",
           core, duty * 100.0, (double)mb, period * 1e6, spin ? "spin" : "sleep", total, (double)lines,
           busy_time / total, lines * (double)LINE / total / 1e9,
           busy_time > 0 ? lines * (double)LINE / busy_time / 1e9 : 0.0);
    free_aligned((void *)buf);
    return 0;
}
