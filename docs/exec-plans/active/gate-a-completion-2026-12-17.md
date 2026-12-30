# Gate A completion plan — 2026-12-17

## Purpose and scope

Finish the SCALEXIO fixed-work contention experiment with complete, identifiable raw timing evidence. Use the existing replay library and models. Prioritize a working three-arm dry run, then the full study. No controller redesign, ASM maneuver, ModelDesk or AURELION is required. The 20-record convention check is explicitly ON HOLD by user direction; all reports retain that outstanding limitation.

Authority: [A12–A14 and S6](../../references/requirements.md), [S4 target guide](../../../scripts/s4/gate_a/target/README.md), [baseline/deviations](../../references/implementation-baseline-and-deviations.md). Preserve `current-five-state-N40-physical-input-v1`: DEV-01, DEV-02 and DEV-03 remain declared deviations. Gate A timing evidence does not establish full Version 5 numerical conformance. Use the dedicated Gate A timing solver variant, not the ordinary controller solver.

## Progress — reconciled 2026-12-18

- [x] F1 library and exported frozen payloads: 10 eligible records, five per stratum.
- [x] PC batch, solver variants, actual cap-port tests and disposable harness checks passed.
- [x] Armed target replay and separate aligned-buffer 1 ms load model implemented.
- [x] ConfigurationDesk build/download reported successful; target MF4 confirms both processes operational.
- [x] K=0 target commissioning: 200 solves over all 10 records; rec1_004 includes previously missing channels.
- [x] Eleven idle calibration trials consolidated; nine-level achieved timing table saved.
- [ ] Review/freeze calibration; retain measured deviations and verify hardware/build/capture fingerprint.
- [ ] S4 100%-load solver dry run and audit.
- [ ] S4 absent-load-model dry run: deferred by user.
- [ ] S4 20-record original-log convention addendum: ON HOLD by user, not passed.
- [ ] S6 warm-up, full separate-day sessions, completeness analysis and final report: separate later work.

## Current files and boundaries

- Current status/evidence index: scripts/s4/gate_a/DELIVERABLES.md; it supersedes historical progress entries.
- PC model/runner: gateA_batch_pc.slx and ecu.s4.gate_a.runPcBatch.
- Target models: gateA_target_replay.slx (armed, gated, compact outputs) and gateA_memory_load.slx.
- Timing build: run_build_gate_solver.m; explicit full_iterates/no_iterates variants. Selected minimal target name eo_gate_timing_min_target; legacy eo_gate_timing_target remains a separate identity.
- ConfigurationDesk: Project_001_GATE_A_PREP/Application_001, two executable processes. Exact deployed binary/library identity and hardware/core manifest remain unverified.
- Evidence: data/S4/F1/gate_a/dry_run/commission_rec1_003 and commission_rec1_004; calibration/cal_01.
- Only F1 is verified. Other S4 dataset/analysis deliverables and F2–F4 are not certified by this Gate A plan.
- Ordered tasks below retain implementation/acceptance guidance; their existence does not mean the associated experiment passed. Tasks 8–9 are S6, not S4 completion requirements.

## Ordered tasks and acceptance

### 1. Freeze the measurement and identity contract

Do this before model edits to avoid repeated recorder changes.

Define one row per completed solve, keyed by `session_id`, `condition_id`, `record_id`, `repetition_id` and a monotonic `solve_id`. Record IDs map to original recording, instance, k and logged-active stratum in an immutable library table. Save trial-order seed/order and library checksum.

Required/essential live signals:

| Group | Signals/evidence | Capture |
| --- | --- | --- |
| Identity | record_id, repetition_id, solve_id, condition_id, load_level_pct, phase | Hold stable through result capture |
| Solver | commanded_cap, actual sqp_iterations, solver_status, result_valid, returned record/solve identifiers | Every completed solve; actual count must equal 5 |
| Lifecycle | armed/enabled, reset acknowledgement, busy, done, driver_fault, failure reason | Observe acquisition/reset boundaries |
| Controller RTOS | task turnaround, task call counter, overrun count, native timestamps | Task rate, not slow display refresh |
| Load | requested cache lines K, requested level, load-task turnaround, call counter, overruns, initialization/step error | Native 1 ms task rate |
| Useful cross-check | solver_time_s, qp_time_s, linearization_time_s, first command u0 | Every solve; solver time is not whole-task turnaround |

Whole-horizon SQP histories are not required in target timing MF4. Native task timestamps are retained without interpolation/renumbering. Verify whether turnaround describes the current or previous invocation, using controlled records and counters; never assume it aligns with result_valid on the same captured sample.

Acceptance: approved signal inventory and exact discovered ControlDesk paths, no guessed variable names; one offline join can associate each solver result with its own task timing. Readiness checks use the required signals, not only all currently selected recorder channels.

### 2. Finish target replay controls and timing build

- Preserve the PC model. Modify only the target copy and its maintained helpers.
- Add a tunable ARM/START command and explicit idle state so the recorder can start before replay. Remain idle after done. Reset once per independent solve; do not continuously call acados_reset while idle during load calibration.
- Install complete frozen fields while reset, acknowledge reset, execute exactly once, capture result, then advance. Read back cap and result IDs. Reject wrong IDs, invalid results and timeout.
- Add repetitions and condition/session scheduling without rerunning a moving vehicle scenario. Precompute the random schedule on the host; do not perform randomization or file I/O in the timed task.
- Separate untimed warm-up, reset, calibration and measured phases. Provide count/phase signals and explicit abort state. Do not silently retry a failed timed solve as if it were the same trial.
- Audit target timing instrumentation. Current solver stores/extracts full iterates even when logging is disabled. Determine a minimal timing build with documented instrumentation and preserve the required port contract. Avoid collecting large histories inside the timed task unless explicitly justified; freeze the resulting build before measurements.
- Verify 1e-20 tolerances and minimum step norm 0 from generated options, cap rounding/clamping to [1,200] and no stale inputs. Run the ACTUAL S-function at caps 1,3,10 on PC, not only native checkCaps. Repeat count verification on target.
- Check constant replay data are included in generated code and their order/dimensions match the exported library.

Acceptance: an armed PC test executes the scheduled number of unique solves, waits idle before/after, fails explicitly on injected bad IDs, and preserves frozen inputs. Saved target build settings and source hashes identify the exact tested binary. No convention-check pass is implied.

### 3. Build the separate load model

Use existing `gate_memory_load.c/.h`: allocate once at initialization, step K cache lines, release at termination. No custom threads or per-step allocation. Initialization failures abort with a visible status.

- First verify processor/LLC. For confirmed HCP P04 use 64 MiB; do not assert this hardware identity from its IP address.
- Step runs in a 1 ms task; each 64-byte line gets one word written.
- Expose K, initialization status, step status, and diagnostic identity.
- K=0 keeps the load task active but performs no writes. No-load-model must be a separately built application arm, not a disabled task pretending the model is absent.

Acceptance: allocation-once verified; K=0 performs zero writes; nonzero K executes fixed work; errors exposed and turnaround recorded.

### 4. ConfigurationDesk integration and build

- Import target replay copy; analyze topology and task information.
- Import load model and configure two separate application processes/cores.
- Read processor type and actual core IDs. Neither core may host background threads/host services. Record controller, load and service-core IDs; no plant core is needed for this replay application.
- Check 50 ms controller scheduling initially, 1 ms load task, priorities, startup period scaling=0, OpenMP off, no custom threads. If timings require a revised replay period, decide and document it before freezing sessions; do not silently change overrun policy.
- Confirm dedicated solver source registration, Linux .a libraries and correct include/header packaging. Reject host DLLs/libraries and ordinary-controller sources in the Gate package.
- Build the with-load and no-load-model application arms. Keep manifests and hashes for both.

Acceptance: topology analysis, code generation and Linux linking pass; no missing ports/dependencies; actual target app identity and mapping recorded. Deployment/start is a separate explicit lab action, never hidden inside a preparation command.

### 5. Commission ControlDesk acquisition with one record

- Discover real variable paths from the built application; configure essential signals from task 1.
- Start measurement/recording while controller is idle, then arm the replay.
- Replay one record; confirm reset/solve/result transitions and five executed iterations. Map recorded task turnaround to that solve using counters.
- Confirm the target stays alive and idle after done. Stop/finalize MF4; checksum it and verify required channels, nonempty samples and IDs offline.
- Measure and document host-service capture overhead and timestamp/turnaround resolution. Keep capture settings fixed across arms/levels. Verify no lost data at the selected channel set; use identical controller recording configuration across arms.

Acceptance: one usable, complete MF4 with unambiguous result/timing association. Application faults preserve available recording and end acquisition; no target health polling is added inside timed work.

### 6. Calibrate all nine load levels

Hold controller idle. Calibrate integer K for levels [0,1,2,5,10,25,50,75,100] percent from actual LOAD TASK turnaround. Targets are level/100 times 1 ms; 100 percent targets 0.9 ms to avoid self-overrun. Keep measured achieved values, not only nominal requests.

Save `Level_pct`, `CacheLines`, `MeasuredTurnaround_s`, `ControllerIdle`, observation duration, spread/resolution, load overruns and build/core identity. Existing `prepareDryRun` requires the first four columns. Freeze K before measured runs.

Acceptance: all nine measured rows; zero level K=0; 100 percent near 0.9 ms without unreported load-task overruns. Retain failed calibration trials separately.

### 7. S4 three-arm dry run — first operational milestone

Use `scripts/s4/gate_a/run_prepare_dry_run.m` after reviewing its input paths and supplying measured calibration. It calls `prepareDryRun`, producing a seeded schedule, NOT measurements.

Run 10 records under no-load-model, with-load K=0 and with-load K100: 30 scheduled record/condition tests under the existing preparation protocol. Check five executed iterations, correct IDs, turnaround association, no omissions/duplicates, raw storage and application completion. Record exclusions and reasons. Compare numerical results across identical frozen records/conditions to detect wiring/state contamination; timing may vary.

Acceptance: complete dry-run manifest plus MF4 files and an offline validation report. Fix failures before full sessions. Do not label this dry run a Gate A verdict.

### 8. Full Gate A sessions

- Before each session, perform the separate 200-solve untimed warm-up on a fixed record, then reset. Keep warm-up evidence separate; do not delete measured outliers or scenario solves.
- For every record and each of nine calibrated levels: 20 measured solves at cap 5. Include 20 solves per record in the separate no-load-model arm as well.
- With 10 records: 1,800 with-load plus 200 no-load-model = 2,000 measured solves/session, 6,000 across three sessions; warm-up/calibration/cap tests are separate.
- Use a seeded, saved randomized protocol. Document application-arm ordering where rebuilding/loading prevents unrestricted trial-level randomization. Do not claim randomization the coordinator did not execute.
- Three sessions must be on separate days. With one session report medians only; with two retain provisional status. There is no same-day substitute for the requirement.
- Keep every raw timing, label failures/exclusions, and count missing or non-five-iteration results. Avoid automatic retries that silently replace failures.

Acceptance: expected-versus-observed solve table per session/record/condition, raw checksums, exclusion counts, fixed calibration/build/core mapping and complete session fingerprints.

### 9. Analysis and report

Write the decision rule BEFORE inspecting study results:

- Per record/level median pools its measured solves over sessions.
- Spread = largest minus smallest session median at zero load, bounded below by timing resolution.
- Condition (a): median at 100 percent minus median at zero exceeds 3 times spread.
- Condition (b): no adjacent load-level median decreases by more than spread.
- Gate passes if at least 80 percent of eligible records satisfy BOTH. Report fractions for (a), (b), and both separately.
- Keep no-load-model separate from K=0. Retain raw values; flag outliers without deleting them. Report medians and 5th/95th percentiles with definitions.
- Document that only Family 1 is available (10 of the possible 40 records), retained baseline deviations, paused convention check, capture overhead, resolution and any protocol departures. Do not claim all-family or full-conformance evidence.

Acceptance: analysis reproducible from saved MF4, manifests, library, calibration and fingerprints, without rerunning hardware.

## Storage and reproducibility

Under `ecu.io.dataRoot()/S4/F1/gate_a/` retain existing library/target_library and pc_replay. Proposed target folders: `calibration/<session>/`, `dry_run/<session>/`, `study/<session>/<arm>/`, `analysis/`. Finalize exact naming before acquisition. Each contains README maps, manifest, original MF4 and checksum; scalar exports never replace raw files. Store scheduling seed/full order, record mapping, requested and achieved load, all failures, compiler/library/solver hashes, core/host settings and calibration version. MF4-to-MAT conversion stays manual unless separately requested.

## Fastest execution order

1. Freeze signals/IDs and timing instrumentation once.
2. Finish target driver and load model; perform their focused PC checks.
3. Import/build/map once; commission one-record recording.
4. Calibrate all levels once per frozen setup.
5. Complete the three-arm dry run and validate it immediately.
6. Start the first full session as soon as the dry run passes; reserve the next two separate-day sessions.
7. Build offline completeness/report checks while no hardware run is active.

Do not rerun passed PC batch or entire numerical studies after documentation/UI-only changes. Recheck affected behavior after solver/driver/build changes. Avoid adding full iterate streaming, vehicle visualization or unrelated model work to this path.

## Recovery and risks

On a failed solve keep record/condition IDs and all available data; fail the run explicitly or mark the exclusion according to the frozen protocol. On application stop, finalize recorder where possible and stop measurement; do not auto-restart/reload. Resume only an identified missing trial in a new attempt with provenance; never overwrite raw evidence. A code/build/core/capture-setting change invalidates direct pooling until compatibility is justified or a new session series is started.

Known remaining risks: missing immutable deployed build/core/capture metadata; unquantified capture overhead and timer resolution; controller task overruns retained as observations; task-turnaround lag association is capture-specific; stale model/cache regeneration can invalidate provenance. Build/acquisition now have operational evidence. No 100%-load or absent-load solver dry-run result is claimed.

## Discoveries

- rec1_003 demonstrated 200 cap-5 solves and next-sample task-turnaround association, with 79 controller overruns and nine missing channels.
- rec1_004 includes those nine channels, 200 unique trials, five iterations/status 2, completion without driver fault; controller overrun delta 80, load delta zero.
- Calibration uses actual recorded K, not misleading filename labels; all 11 trials passed idle/error/sample checks. Nine candidates are measured, not yet frozen.
- Full-iterate equivalence does not replace the paused original-log convention addendum.

## Decisions

- Preserve the selected numerical baseline and ordinary controller builds.
- Pause convention validation without claiming completion.
- Reuse existing models/library/helpers; no duplicate dynamic harness builder.
- Treat single-record acquisition and the three-arm dry run as mandatory integration checks before full sessions.
- Keep all raw data; perform large/full-iterate diagnostics on PC separately from target timing capture.

## Outcomes

Current outcome (2026-12-18): F1 PC preparation, operational target commissioning and measured calibration table exist. Next is calibration review and 100%-load dry-run evidence. Absent-load dry run is deferred; convention check remains on hold. No S6 study verdict. Entries below retain dated history and may describe earlier states.

2026-12-17 task 1: signal/identity specification saved in scripts/s4/gate_a/target/SIGNAL_CONTRACT.md and gate_signal_contract.json. Existing 12 target outputs inspected. Added an explicit trial-key/record-key distinction, no-load channel applicability and native timing association requirements. Task 1 native-binding/one-trial acceptance remains pending target implementation/build. Next: task 2 target controls, repetitions and instrumentation. No target acquisition or model edits.

2026-12-17 task 2 progress: armed target driver, explicit trial/record IDs, 200 randomized scheduled repetitions, abort/fault/completion metadata and solver execution gating implemented. Default idle; warm-up mode available. PC test: 10 actual solves, IDs 1..10, five iterations each, completion without fault. Model saved. Timing-instrumentation minimization, Linux target build, native logging/load integration and full acquisition remain pending. Convention check stays on hold.

Timing instrumentation implementation is planned in gate-a-solver-variants-2026-12-17.md: explicit full_iterates/no_iterates builds and caches, stable first 27 ports, one build entry and verified numerical equivalence before target timing. No solver regeneration performed for this planning step.

Load-model progress: professor docs/wsload/wsload.c and its dSPACE-port README reviewed. Existing fixed-K body wrapped in a 1 ms S-function, buffer aligned to 64 bytes, saved gateA_memory_load.slx with tunable K and status outputs. PC K=0/100 and repeated init/free passed. Source reference unchanged. Actual processor/LLC, core mapping, Linux build and calibration remain pending.

Deliverable tracking: scripts/s4/gate_a/DELIVERABLES.md lists PC passes, prepared files, target evidence still pending and the paused convention check. Update both tracker and plan as each milestone is verified. Next: ConfigurationDesk import/hardware and core mapping.

Target rec1_003 audit: operational zero-load replay passed all 200 result/count/iteration checks. 79 controller overruns; load zero. Next-sample turnaround association observed with exact one-call counter increment in all 200. Nine recorder channels and provenance manifest remain open. Report: data/S4/F1/gate_a/dry_run/commission_rec1_003/README.md. No calibration/study verdict or overrun-policy change.

2026-12-18: Reconciled tracker/plan, added standalone rec1_004 audit with explicit limitations; original filename/checksum reconciliation remains pending, separated S4 preparation from S6 execution. No new target work performed.

## Presentation maintenance | 2026-12-29

At each verified study milestone update the [S6 presentation](../../build-and-platforms/S6_PRESENTATION.md) alongside the [lab runbook](../../build-and-platforms/S6_SCALEXIO_PROCEDURE.md). Preserve the decision history. Record source paths and checksums, hardware/build settings, capture flow, measured counts and exceptions, supporting tables, reason for the decision and next action. Keep operator reports, lab calibration, formal acquisition and office analysis distinct.

Current order supersedes earlier scheduling notes. Verify the proposed 121 ms setting derived from the 50 ms pilot, collect three sustained runs, restore Day 1 settings and collect Gate A Day 2 including controller only. Day 1 is operator-reported. Day 3 remains deferred and the two-day reading provisional. No formal conclusions yet.
