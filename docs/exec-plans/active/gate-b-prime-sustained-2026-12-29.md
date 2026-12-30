# Gate B-prime sustained replay implementation plan

2026-12-29 | Proposed implementation, lab acquisition only

## Purpose and scope

Collect three sustained SCALEXIO runs before Gate A Day 2. Preserve the Day 1 Gate A configuration for the two-day provisional comparison. Office PC owns analysis. See [S6 and A14](../../references/requirements.md), [baseline](../../references/implementation-baseline-and-deviations.md) and [collection procedure](../../build-and-platforms/S6_SCALEXIO_PROCEDURE.md#9-gate-b-prime-sustained-load-acquisition).

Keep acados timing no_iterates, five states, N40, physical inputs and the same ten frozen F1 payloads. Preserve DEV-01 and existing initialization conventions including DEV-10. No OCP redesign, online warm-start shift, full histories, memory-load task or changes to ordinary controller behavior. Proposed new names below are not existing artifacts.

## Progress

- [x] 2026-12-29 inspected the source driver, generated timing wrapper and S6 protocol.
- [ ] Freeze Gate A artifacts and confirm target timing, thermal and recorder capabilities.
- [ ] Build isolated wrapper and driver, verify numerics and cadence on PC.
- [ ] Commission dedicated target application, pilot and freeze period.
- [ ] Collect three runs, preserve files and restore Gate A for Day 2.

## Discoveries

The existing src/+ecu/+s4/+gate_a/targetReplayDriver.m asserts reset and solve on different hits. It checks delayed feedback and normally assigns the next reset on that same hit. Its warm-up repeats record 1 for 200 solves. The generated sibling ECUControl/offline/eo_gate_timing_min_target/c_generated_code/acados_solver_sfunction_eo_gate_timing_min_target.c resets and returns at lines 339-350. A second stock reset block exists near 418. Simply asserting both commands or removing the return cannot implement the protocol reliably.

## Decisions

Prefer a separate gateB_sustained_replay.slx, dedicated generated solver name/cache and separate controller-only ConfigurationDesk application and ControlDesk experiment. Preserve both Gate A applications and recorder mappings. Only the Gate B generation path should opt in. Keep the existing 17 inputs and 27 timing outputs and add run metadata outside the solver. No external trigger per solve. Use a single synchronous call with no catch-up loop or background thread.

## Ordered implementation and acceptance

### 1. Capture and isolate

- In MATLAB run the following read-only checks. Inspect the loaded diagram, enabled subsystem, delays, demux, sample times and packaging callbacks before copying. Preserve unsaved edits. Trace the generation path from createTimingSolver through patchCap, template, MEX and SIC dependencies.

~~~matlab
disp(ecu.project.root())
which ecu.s4.gate_a.targetReplayDriver -all
which ecu.s4.gate_a.createTimingSolver -all
which acados_solver_sfunction_eo_gate_timing_min_target -all
disp(bdIsLoaded('gateA_target_replay'))
~~~

- Save Day 1 build, library hash, task settings, recorder mapping and tunables where available. Flag any unknown identity. Verify target monotonic time, scheduler period resolution, CPU thermal zone and native timing counters. Avoid generated filenames and exported symbol collisions. Keep the Gate A project selectable without rebuilding.

### 2. Generate a dedicated synchronous wrapper

- Extend the generator with an explicit sustained option defaulting off, distinct solver identifier and fingerprint including the wrapper change. Scope edits to generation source. Guard both expected reset sites against template drift. Regenerate twice and confirm identical behavior and unchanged Gate A sources.
- Disable execution while idle. Preserve reset-only behavior for an explicit boundary command. On each enabled sustained hit validate identifiers, reset exactly once before loading the payload, restore every problem input and initial guess, set cap 10 and solve exactly once. Suppress the later duplicate reset. Fail closed on reset error. Publish the current ID, tick, status, actual iterations and valid bit after the call. Confirm reset acknowledgement semantics independently of result validity.
- Reuse all frozen data, including parameters, bounds, X, U, pi, lam and lower/upper slacks. Verify effective solver initialization with snapshots on PC. Do not feed the preceding solution into the next record. Allocate at startup and retain single-thread operation.

### 3. Driver, model and timing

- Create sustainedReplayDriver.m and a separate model under models/components. Latch run ID and settings on an idle arm edge. Use a fixed cap 10 for formal runs. Reject accidental live changes. Support abort, fault reason, done and deliberate rearm. Keep pilot and formal run IDs distinct.
- Use elapsed target time. Idle for 60 s with temperature capture and zero solves. Warm up for 60 s cycling 1 through 10. Start the measured sequence at record 1 and mark the first measured reset before loading it. Keep the target running. Measure for 1500 s, stop launching at the first hit at or beyond the endpoint. Save actual boundaries and scheduler quantization.
- For zero-based phase launch index j, record = 1 + mod(j,10). Increment solve ID across phases. Validate delayed result against the previous launch while issuing the next one. Keep current request and previous result metadata distinct. Drain the final feedback and native timing sample before done. Avoid an algebraic feedback loop.
- Verify exactly one launch per active task activation, no hidden reset-only gaps, and no calls during idle or after completion. Compare elapsed timestamps against the period grid to detect skipped activations. Record overruns and missed periods. Never fill gaps with burst solves. Preserve partial logs on failure.

### 4. PC and short target checks

- Compare all ten records at cap 10 against the existing reset-then-solve timing variant. Compare status, actual count, command, final trajectories, multipliers, slacks and residuals. Expect identical deterministic PC results on the same backend. Investigate differences before timing. Repeat in changed order and across the 10-to-1 wrap to detect carryover.
- Exercise shortened test phases, first and last delayed results, abort, rearm, stale ID, reset failure, count mismatch and invalid status. Establish status/count policy before formal acquisition. Save anomalous actual counts. Never substitute cap for executed iterations.
- Update the new diagram with set_param('gateB_sustained_replay','SimulationCommand','update'). After PC checks and build authorization, use slbuild('gateB_sustained_replay') with the verified SCALEXIO packaging configuration. Inspect the resulting SIC and application for the dedicated wrapper and one controller process. Confirm no load task, startup scaling zero, fixed priority/core and no OpenMP.
- Commission with a short recording covering at least two complete cycles. Check returned IDs against task counters, verify native turnaround sample offset including the last solve, and measure recorder overhead. Check storage and transfer capacity for 27 minutes. Restore and verify formal durations.

### 5. Pilot and formal acquisition

- Use a conservative initial supported period. Capture 60 s of active warm-up and determine P99 of associated native controller turnaround, including reset and initialization. Exclude idle and drain ticks. Record the percentile method, units and raw pilot. Use 1.1 times P99, proposing upward rounding to the next supported period. Record requested and applied values. This is a commissioning calculation. Office PC handles study statistics.
- If necessary regenerate and reload the dedicated model, then recheck cadence, timing alignment and period on the final build. Compare final warm-up P99 with the chosen setting and document any discrepancy before proceeding. Keep the period frozen during acquisition. A 90 percent busy fraction is an aim, not guaranteed.
- Start recording before arm. For each of runs 1, 2 and 3 capture a fresh 60 s idle, 60 s warm-up and 25 min measurement. Save starting conditions and any gap between runs. Capture temperature with path, units and rate or explicitly mark unavailable. Do not assume idle restores the same temperature.
- Record timestamps, run/phase, request and result IDs, record index, cycle, job tick, cap, actual iterations, status, valid, reset, fault, counters, native task turnaround, overruns, preemptions where available and solver time as a diagnostic. Keep large histories off. Check saved coverage and counters before leaving the lab.
- Save distinct raw MF4s, hashes, build/period/library manifests, pilot, failed attempts and notes under the project data-root policy. Hand off to office PC. Restore Gate A cap 5, original task period, applications and recorders. Record time since sustained runs and starting temperature. Use the separate Gate A warm-up and scheduled Day 2 arms.

## Risks and recovery

If the wrapper cannot be isolated, stop before overwriting Gate A. If time or temperature sources are unavailable, distinguish mandatory timing from optional temperature. If recorder samples drop, fix acquisition and repeat the short test. If IDs, counts or cadence fail, preserve the attempt, diagnose and rearm with a fresh identity. Never classify finite Gate A batches as sustained evidence. Restore the preserved Gate A setup if commissioning fails and record the blocker.

## Outcomes

2026-12-29 planning only. Target capabilities, exact period, cap-10 behavior and sustained feasibility remain unverified. No build, deployment, collection or analysis performed. Next milestone is isolation and interface inspection.

### 2026-12-29 implementation update

- [x] Standalone Gate B source derivation, reset patch, model and host regression. See [build instructions](../../build-and-platforms/S6_SCALEXIO_PROCEDURE.md#build-and-operate-the-dedicated-model).
- [x] GCC 8.1 produced unequal results. Using the Gate A host compiler GCC 14.2.0 restored exact agreement over 20 solves across all checked fields, including the first command, trajectories, multipliers, slacks, cost, status and residuals. Verified 25 protected files unchanged. Gate B reset uses fixed-size local storage.
- [x] Synthetic clock test at 100 ms, 600 warm-up and 15000 measured hits, rearm and abort. Alternate 36 ms diagram update only, not a selected period.
- [ ] Verify scheduled vs actual elapsed time, temperature and recorder overhead on target. Generate SIC and commission separate application before formal collection.

## Presentation maintenance | 2026-12-29

At each verified study milestone update the [S6 presentation](../../build-and-platforms/S6_PRESENTATION.md) alongside the [lab runbook](../../build-and-platforms/S6_SCALEXIO_PROCEDURE.md). Preserve the decision history. Record source paths and checksums, hardware/build settings, capture flow, measured counts and exceptions, supporting tables, reason for the decision and next action. Keep operator reports, lab calibration, formal acquisition and office analysis distinct.

Current order supersedes earlier scheduling notes. Verify the proposed 121 ms setting derived from the 50 ms pilot, collect three sustained runs, restore Day 1 settings and collect Gate A Day 2 including controller only. Day 1 is operator-reported. Day 3 remains deferred and the two-day reading provisional. No formal conclusions yet.

2026-12-29 | Run 3 commissioning passed at 121 ms. gateBprime_121ms_commissioning.mf4 (SHA-256 e975f8a2038c0b38cb0b2340bdb31118905286fceffb3e475cda967c8890172d). 496 consecutive valid cap-10 solves, all status 2, correct IDs and cyclic order, done, zero faults or overruns. Idle and active phases each lasted 60.016 model seconds. Recorder timestamp intervals varied, while task counters advanced by one and active model steps were 121 ms. Next-sample native turnaround exceeded solver time by 37.9 to 65.8 us. Median 92.099 ms, P95 109.490 ms, P99 110.034 ms, maximum 110.326 ms. Keep the B50-derived 121 ms setting for formal runs. The confirmation P99 times 1.1 is 121.037 ms. Temperature unavailable. Formal runs pending.

2026-12-29 | Formal Run 1 verified. gateBprime_run01.mf4, SHA-256 31d39725754a4011585b054e4f4aedc3dfcbf317da7dd84d6796178b647b9bc9. Select run_id 4, pilot_mode 0, phase 3 for analysis. Exclude initial pilot 3 tail. At 121 ms, 496 warm-up and 12,397 measured solves, 10 iterations each, correct cyclic order, consecutive IDs and task counters, zero faults and overruns, done. Next-sample timing confirmed. All commissioning channels plus TaskClock/Out1. Preserve this set for runs 2 and 3. Office analysis pending.
