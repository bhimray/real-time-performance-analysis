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
solver regeneration. Build artifacts use <project-parent>/ECUControl/offline/eo_gate_timing*.

## Follow-on S6 (not performed by S4 preparation)
Use the frozen library: 20 solves per record/load level, three sessions on separate
days, prescribed warm-up/randomization and no-load-model arm. Exclude/count calls
that do not execute five iterations. Apply the predefined spread/monotonicity rule;
do not infer a Gate A verdict from the S4 dry run.

## Prepared replay model
`models/components/gateA_target_replay.slx` is the target copy of the passed PC batch model. It retains the frozen 10-record driver, uses dsrt.tlc, remains alive after completion, and exposes done/fault plus compact result outputs. PC signal logging is disabled. The driver currently runs one pass; repeated/session-level protocols and host-controlled arming are not implemented. This model has passed diagram update only, not code generation, target compilation or measured acquisition.

The timing solver cache has a dedicated rtwmakecfg.m and gate_target_registration.json using its own generated solver C files and the existing verified SCALEXIO Linux archive locations. Maintained hook source is rtwmakecfg_gate_a.m. Keep it installed beside the timing MEX for DSRT dependency packaging; this is not the ordinary controller hook. Revalidate dependencies after regeneration or relocation. Windows simulation uses its MEX; Linux target compilation uses C and .a dependencies.

Before timing certification, check cap rounding/clamping and commands 1/3/10, warm-up/session protocol, instrumentation overhead, measured task timing and separate load-core assignment. No load model/core mapping, ConfigurationDesk import, target build or deployment is claimed by this preparation.

Measurement/identity specification: [SIGNAL_CONTRACT.md](SIGNAL_CONTRACT.md) and [machine-readable inventory](gate_signal_contract.json). Native paths remain unverified until the target is built.

## Armed repeated-trial driver (2026-12-17)
Target model now calls maintained ecu.s4.gate_a.targetReplayDriver. gateReplayControls is a tunable nine-element model-workspace Simulink.Parameter: [arm; abort; session_id; condition_id; load_level_pct; K; repetitions; warmup; settleSteps]. Default [0;0;1;0;0;0;20;0;10] stays idle. Arm is a rising edge; use abort to stop a busy batch. Controls 3..9 are latched at arming and changes while busy fault. Driver snapshots the frozen, seeded gateSchedule (default 200 randomized record/repetition pairs, seed 20261116); changing repetitions requires preparing a matching schedule before building. warmup=1 performs 200 untimed solves on record 1; record it separately, then dearm/rearm for measured trials. Solver reset happens before each solve; the enabled SolverExecution subsystem prevents repeated reset/solve calls during idle and settling.

record_id is the frozen library index. solve_id is monotonically allocated during the application lifetime and supplied as the solver run_id; result_solve_id is the returned identifier. All 17 contract metadata fields are exposed; done/fault remain latched until a new arm. Reinitializing the application requires a new session identity. Native ControlDesk paths and tunability still require target-build verification. The load model is not yet connected; condition/K outputs are requests, not proof that the desired load was applied.

PC validation: 10 actual frozen-record solves with unique IDs 1..10, five iterations each, done and no fault; defaults restored to arm=0 and 200-trial schedule. State checks also verified idle/reset/result transitions. Full 200-trial target acquisition, native timing, abort/error injection matrix, and timing instrumentation minimization remain pending. Do not claim complete Gate A commissioning from these checks.

## Professor wsload reference and load model
Reference docs/wsload/wsload.c is preserved. docs/wsload/README.md prescribes the dSPACE port: one fixed K-line write loop per 1 ms task, no desktop timing/spin/sleep loop or custom thread. gate_memory_load.c implements this port with a 64 MiB buffer, 64-byte-aligned allocation, an 8-byte volatile write per cache line, persistent wraparound index, initialization-only allocation/page touching and matched termination/free. Confirm the actual processor/LLC before using the 64 MiB HCP P04 convention.

Saved model: models/components/gateA_memory_load.slx. Tunable model-workspace gateLoadCacheLines defaults to 0. Outputs: cache_lines_applied, load_init_status, load_step_status, buffer_bytes. The native load task turnaround/counters/overruns must be selected separately in ControlDesk. K is a calibrated cache-line count, not a percentage. Set it from measured target calibration. The separate no-load-model application must omit this model entirely.

Build command: run("scripts/s4/gate_a/run_build_gate_load.m"). It compiles the Windows test MEX and installs C/header/DSRT registration under <project-parent>/ECUControl/gate_a/memory_load; it does not build or deploy Linux. PC checks K=0 and K=100 passed with successful repeated initialization/termination at 1 ms. No target calibration/core mapping is certified.


Cache relocation (2026-12-29): ECUControl now resides at C:/Users/zxw240006/Documents/bxr240009/ECUControl, alongside the project checkout. Maintained MATLAB cache callers derive this location from fileparts(ecu.project.root()). Generated text manifests and saved report paths were relocated; historical build fingerprints retain their original source evidence. Regenerate SIC packaging when it still references the former LOCALAPPDATA directory. No target application was rebuilt or deployed by the relocation.


## Tunable iteration cap (2026-12-29)
The target replay model owns scalar double Simulink.Parameter gateIterationCap, default 5, Min=1, Max=200, ExportedGlobal. ReplayDriver consumes it as a tunable chart Parameter; existing signal ports and solver wiring are preserved. The driver rounds finite requests and clamps them to [1,200], latches the effective cap on the arm rising edge, overrides packed solver input 3166 (S-function input 14), logs it as commanded_cap, and compares returned iterations against it. Nonfinite requests cannot arm. Changing the effective cap while busy faults with failure_reason=7; change while idle, dearm/rearm for the next batch. Legacy function calls without the optional ninth cap argument retain default 5. Gate A uses 5; the sustained test can request 10, but sustained scheduling is separate work.
Regenerate/rebuild the controller SIC/application and reload its SDF before locating gateIterationCap in ControlDesk. Parameter Min/Max are metadata; runtime rounding/clamping enforces the actual solver range. Diagram update and synthetic driver boundary/rounding/completion checks passed; target tunability and variable-path binding remain to be verified on the new build.
