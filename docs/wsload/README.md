# Write-streaming interference load: desktop reference and dSPACE port

`wsload.c` is the desktop reference. It is a single thread, pinned to one core, that writes one 8-byte word per 64-byte cache line through a large buffer. Its intensity is a duty cycle inside a 1-ms period.

- Linux build: `gcc -O2 -o wsload wsload.c`
- Windows build: `gcc -O2 -o wsload.exe wsload.c` (MinGW-w64) or `cl /O2 wsload.c`
- Usage: `wsload <core> <duty_percent> [buf_MB] [period_us] [seconds] [idle=spin|sleep]`

## Port to the dSPACE load model (SCALEXIO, later MicroAutoBox III)

On the real-time target the task scheduler provides the period, so the port needs no timing loop.

1. **Initialization (once).**
   - Allocate the buffer: 64 MB on SCALEXIO HCP P04 (18 MB L3), 16 MB on MicroAutoBox III.
   - Touch every page once.
   - Keep a persistent write index.
2. **Each 1-ms task step.**
   - Write `K` cache lines, one 8-byte word per 64-byte line, through a `volatile` pointer so that the compiler cannot remove the stores:

     ```c
     static volatile uint64_t *buf;     /* nlines * 8 words = nlines * 64 bytes */
     static size_t nlines, idx;         /* idx counts cache lines               */
     static uint64_t v;

     for (i = 0; i < K; i++) {
         buf[8 * idx] = v++;            /* one store per cache line             */
         if (++idx == nlines) idx = 0;
     }
     ```
   - `nlines` = buffer size in bytes / 64. The index never leaves the buffer.
   - `K = 0` is the level w = 0: the model runs and writes nothing.
3. **Calibration (block S4).**
   - For each target level w ∈ {1, 2, 5, 10, 25, 50, 75, 100} %, find the `K` for which the load task's turnaround time is about w × 1 ms. Read the turnaround time in ControlDesk.
   - Record the table (w, K, measured turnaround time).
   - For w = 100 %, aim at 0.9 ms so that the load task itself does not overrun.
4. **Placement.** The load model runs on its own core. That core is neither the controller's core nor the core that hosts background threads and the host service.
5. **Build rules.** No threads, no dynamic allocation after initialization, compiler optimization on (record the flags).

The reported write volume counts cache lines × 64 B. Actual memory traffic is about twice that.
