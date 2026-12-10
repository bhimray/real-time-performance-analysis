# Gate A target commissioning map

| File/source | Role |
| --- | --- |
| gate_memory_load.c/.h | Init/step/free API for a dedicated 1-ms memory-load model |
| ecu.s4.gate_a.createTimingSolver | Separate fixed-effort solver cache, optional target interface |
| ecu.s4.gate_a.patchCap | Reapply finite rounding/clamping to generated dedicated timing S-function |
| ecu.s4.gate_a.exportLibrary | Exact recorded initialization/stage-data port payloads |
| run_prepare_dry_run.m | Three-arm protocol from measured calibration |

## Integrate in ConfigurationDesk / Simulink
1. Create two target models using the existing target toolchain: controller replay
   and load. Map them to separate real-time cores. Neither belongs on the core
   hosting background threads/host services. Record actual core IDs and fingerprint.
2. Call gate_memory_init once during load-model initialization; abort on allocation
   failure. Call gate_memory_step(K) from the 1-ms task; no inner timing loop/threads.
   Call gate_memory_free at termination. Allocation is never done in the periodic step.
3. The replay driver resets the solver and supplies every payload field before solve.
   Inequality multipliers remain zero. Check all generated ports, sizes and ordering;
   do not leave stage references or bounds carrying stale values.
4. Use the isolated timing variant, tolerances 1e-20 and minimum-step norm 0. Patch
   its cap code after generation, before compiling; never patch the ordinary solver.
   Test the actual S-function at 1,3,10 on PC, then target. checkCaps alone verifies
   the native solver count, not S-function wiring.
5. Keep controller idle while calibrating K for levels 0,1,2,5,10,25,50,75,100%.
   Record cache-line count and measured task turnaround. At 100% target 0.9 ms,
   not 1 ms. Use 64 MB on HCP P04. No-load-model is a separate application arm;
   K=0 still runs the load task and is not equivalent.
6. Freeze calibrated K. Replay the eligible library under no-load-model, K=0 and
   K100 conditions. Log controller/load turnaround, actual SQP iterations, solver
   status, sample identity, task counters and overruns. Report fewer than 10 eligible
   records explicitly. A protocol/table is not a measured dry-run result.

## Build and regeneration
Use the existing target build toolchain. Header/API source is supplied; no target
library is prebuilt and no ConfigurationDesk project/core mapping is guessed.
The standalone wsload.c under docs/wsload is a desktop reference, not a periodic
target thread to launch inside this application. Reapply the cap patch after each
solver regeneration. Build artifacts use LOCALAPPDATA/ECUControl/offline/eo_gate_timing*.

## Follow-on S6 (not performed by S4 preparation)
Use the frozen library: 20 solves per record/load level, three sessions on separate
days, prescribed warm-up/randomization and no-load-model arm. Exclude/count calls
that do not execute five iterations. Apply the predefined spread/monotonicity rule;
do not infer a Gate A verdict from the S4 dry run.
