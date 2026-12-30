# S6 SCALEXIO procedure and progress

[S6 presentation and evidence tables](S6_PRESENTATION.md)

Last updated: 2026-12-29. This is a living runbook. Update the checklist, evidence links, and progress log after each verified step. A prepared model, successful build, and completed measurement are different milestones.

## 1. Purpose and authority

Use this guide to perform the S6 laboratory studies and prepare their reports. Gate A measures the effect of background memory traffic on fixed solver work. Gate B-prime measures whether sustained solver execution changes throughput and latency. They reuse the S4 frozen library but have different caps and schedules.

Authority: [S6 requirements, PDF pages 39?41](../references/requirements.md#pdf-page-39), [A14 harness requirements](../references/requirements.md#pdf-page-26), and [retained baseline/deviations](../references/implementation-baseline-and-deviations.md). The current implementation retains the five-state/N40/physical-input baseline; report its deviations. This guide does not certify full assignment conformance.

The original-log 20-record convention check remains on hold. Do not mark it passed from a fresh replay comparison.

## 2. Current readiness

| Item | Status and next action |
| --- | --- |
| F1 frozen library | Existing PC evidence: 10 eligible records, five per activity stratum. Confirm deployed library checksum. Other families are not certified. |
| Timing solver variants | Existing PC comparison/cap evidence; use the selected no_iterates build consistently for timing. Record current build identity. |
| Replay and memory-load models | Existing models and earlier target commissioning evidence. New model edits require a fresh SIC/application build. |
| Tunable cap | Implemented 2026-12-29: gateIterationCap, default 5, limits 1?200; diagram and synthetic driver checks passed. ControlDesk tunability on rebuilt target remains unverified. |
| Cache location | Moved to C:/Users/zxw240006/Documents/bxr240009/ECUControl. Refresh SIC dependencies after relocation. |
| With-load ControlDesk experiment | GateA_workload exists. Preserve its settings and unsaved changes. |
| Separate no-load-model application | Application_002_No_Load_Model build files now inspected: SDF references only gateA_target_replay.trc; build report lists controller replay only. Active ControlDesk project is GateA_workload_No_Load. Downloaded target identity/acquisition still need verification. |
| Load calibration | Existing nine-level candidate table; review achieved values and freeze calibration. |
| Gate A dry run | Earlier K=0 evidence exists. Loaded-at-100% and absent-load dry runs remain pending in the tracker. |
| 60-second warm-up | Current driver has a 200-solve warm-up mode. This is not proof of the required 60-second episode. Implement/verify duration control. |
| Sustained replay | Gate B dedicated MEX and model passed short PC tests. Target commissioning, period pilot, temperature capture and three runs pending. |
| Formal S6 measurements | Gate A Day 1 collected per operator. Day 2 follows three sustained runs. Day 3 deferred. Office verification pending. |

Detailed evidence: [Gate A tracker](../../scripts/s4/gate_a/DELIVERABLES.md), [completion plan](../exec-plans/active/gate-a-completion-2026-12-17.md), [solver variants](../../scripts/s4/gate_a/SOLVER_VARIANTS.md), and [signal contract](../../scripts/s4/gate_a/target/SIGNAL_CONTRACT.md). Older status sentences in linked files may be historical; use dated evidence and reconcile changes here.

## 3. Prepare the workspace and freeze inputs

1. Open ECU_RealTime_Control_Performance.prj in this checkout. Confirm the active project root in MATLAB. Preserve unsaved model and ControlDesk changes.
2. Confirm the selected SCALEXIO processor, last-level cache size, available cores, and target connection. Record actual identifiers; do not infer hardware from its IP address.
3. Locate the frozen files under ecu.io.dataRoot():
   - S4/F1/gate_a/library/gate_a_library.mat
   - S4/F1/gate_a/target_library/gate_target_library.mat
4. Verify that the target library contains the same ten records as the eligibility/record map. Preserve original recording, instance, sample k and activity stratum for each record_id. Save the SHA256 checksum and record map in the session manifest.
5. Reuse these same ten records throughout the study. Do not choose records using the timings being studied. Gate B-prime cycles through a fixed order 1 through 10; freeze that order for all runs.
6. Before every solve, reset and reload the complete frozen replay state, parameters, bounds and prescribed initialization. Follow the hardware replay convention, including its prescribed multiplier initialization. Do not carry a previous record's optimized trajectory into the next record.
7. Use the dedicated timing solver: all four SQP tolerances 1e-20, minimum-step norm 0, generated maximum cap 200, OpenMP off. Verify actual executed iterations; the tolerance settings alone do not guarantee a successful cap-length solve.

## 4. Prepare the two application arms

| Arm | ConfigurationDesk contents | Use |
| --- | --- | --- |
| No load model | Controller replay process only; memory-load model and task omitted | Gate A absent-load baseline and all Gate B-prime runs |
| With load model | Controller replay plus gateA_memory_load in a separate 1 ms task/core | Gate A levels 0,1,2,5,10,25,50,75,100 percent |

K=0 in the with-load application still runs the load task. It is a distinct condition from the no-load-model application. Merely disabling a task or setting a condition label does not establish that the load model is absent.

1. Use models/components/gateA_target_replay.slx and, only for the with-load arm, gateA_memory_load.slx.
2. Select the no_iterates timing variant using the maintained workflow in SOLVER_VARIANTS.md. Its S-function is acados_solver_sfunction_eo_gate_timing_min_target. It has 17 inputs and 27 outputs; do not use the ordinary controller's output numbering.
3. When regeneration is needed, inspect and run scripts/s4/gate_a/run_build_gate_solver.m with variant="no_iterates". Prepare the memory-load interface with run_build_gate_load.m when needed. These scripts do not deploy the application.
4. Generate controller SICs and build the two ConfigurationDesk application arms. Preserve existing known working builds. For the load model, allocate its buffer once at initialization; use the verified HCP P04 convention of 64 MiB only after confirming the actual hardware.
5. Assign controller/load processes to separate cores and keep the background-service core free of these tasks. Save actual core IDs, task periods, priorities and startup period scaling (required: 0).
6. Save application, solver/source/library hashes and build manifests for each arm. Refresh ControlDesk's SDF after each relevant build. Re-establish signal paths and turnaround association.
7. Make a separate ControlDesk experiment copy for the no-load arm, bound to its own SDF. Retain the same controller measurement settings. Mark absent load channels not applicable rather than generating zeros.

### Set the cap from ControlDesk

After rebuilding/reloading the SDF, find the exported parameter gateIterationCap in the variable browser; verify its actual path rather than guessing one.

1. Keep the replay idle and set arm=0.
2. Set gateIterationCap to 5 for Gate A or 10 for Gate B-prime.
3. Configure session/condition/schedule controls, start recording, then raise arm.
4. Check commanded_cap equals the intended value and returned sqp_iterations matches it.

Default is 5. Parameter metadata specifies Min=1 and Max=200. The runtime driver rounds finite requests to an integer and clamps to [1,200]. NaN/Inf cannot arm. It latches the cap when armed; changing the effective cap while busy causes a configuration fault. Change it while idle and rearm. The existing nine-element gateReplayControls vector retains its documented order: arm, abort, session_id, condition_id, load_level_pct, K, repetitions, warmup, settleSteps.

## 5. Commission logging before any formal session

Use the exact paths discovered in the built SDF. Adding a signal to the model or variable browser does not establish that the recorder includes it.

| Capture | Required data |
| --- | --- |
| Trial identity | session_id, condition_id, record_id, requested_record_id, repetition_id, solve_id and returned result_solve_id |
| Solver outcome | commanded_cap, actual sqp_iterations, solver_status, result_valid, reset acknowledgement, command_u0 |
| Driver state | phase, arm/busy, warmup flag, done/fault, failure reason, expected/completed solve counts |
| Native controller timing | Task turnaround, call counter, overrun counter; preemption information where available |
| With-load only | Nominal level, requested/applied K, initialization/step errors, buffer size, native load-task turnaround/call/overrun counters |
| Sustained test | Elapsed time and idle/warm-up/measured phase boundaries; CPU temperature and its source path if available |
| Manifest | Build and library identities, core/task settings, schedule/seed, timer resolution, capture settings/overhead, raw-file checksum |

Record controller channels at the native controller task rate and load channels at the native 1 ms load rate. Keep raw timestamps; do not decimate or resample timing evidence. Record temperature at its supported rate and document that rate.

1. Compare the required inventory with enabled recorder signals. Check recorder enabled/write-to-file settings and destination. Use a new recording name for each attempt; preserve prior raw files.
2. Run a short commissioning capture and finalize it. Verify samples, values and units offline. Check reset and identity matching, no duplicate trial keys, no missing required channels, actual cap/count agreement and fault handling.
3. Establish how the native task turnaround corresponds to the solver result using counters. Earlier evidence showed a next-sample relationship for one capture; do not blindly reuse that offset after changes. Reject ambiguous timing joins.
4. Check acquisition bandwidth/buffer behavior and timestamp/turnaround resolution. Keep identical controller capture settings across comparable timing runs.
5. Final x/u/pi/slack outputs must remain available for validation. Full SQP histories belong to separate diagnostic captures unless an explicitly documented timing protocol calls for them. Disabling host recording alone does not remove solver-side history overhead; select the actual no_iterates build for the timing series.
6. For separate full-history diagnostic captures, ControlDesk previously skipped arrays above 10000 elements during SDF import. Raise MeasurementArraySkipThreshold above 211050 (for example 250000), then reload the SDF. This fixes import visibility, not acquisition bandwidth. Do not add full histories to timed recordings without reviewing overhead.

Do not continue to formal acquisition until one finalized commissioning file demonstrates complete capture and unambiguous result/timing association.

## 6. Calibrate the memory-load levels

This section applies to Gate A's with-load arm only.

1. Keep controller replay idle; verify arm/busy/result_valid reflect idle behavior.
2. Run the load task at 1 ms. K is cache lines written per step, not a percentage.
3. For each nominal level 0,1,2,5,10,25,50,75,100 percent, adjust K and measure native load-task turnaround. Target level/100 times 1 ms; at 100 percent aim for 0.9 ms to avoid load-task overruns.
4. Save K, achieved timing, measurement window, task counters/overruns, buffer/error signals, hardware/build identity and raw checksum. Review the existing calibration table before repeating work; retain its achieved deviations.
5. Freeze the accepted table before formal sessions. Use the frozen K for each level. During study runs also record achieved load timing; never assume it equals the nominal level.
6. Complete the S4 dry run with the same ten records in three conditions: absent load model, with-load K=0, and with-load K100. Validate IDs, caps, timing joins and completeness. A load-only calibration is not a solver dry run.

## 7. Gate A formal acquisition

The full protocol specifies three sessions on three separate days. The current campaign stops after Day 2 and remains provisional. Use cap 5. With ten eligible records, collect 20 retained solves per record for each of nine with-load levels and the separate absent-load arm: 2000 planned measured solves per session, 6000 across three sessions. Preserve/count invalid attempts separately; replacements receive new solve identities.

Before collecting results, write down the decision rule in section 8, the exclusion policy, schedule seed/order, warm-up protocol and capture settings.

For each session:

1. Save session date/ID, hardware/core/build/library/calibration identity and the planned randomized record-by-level order. Where application changes prevent full interleaving, save the actual blocked/counterbalanced arm order and disclose the restriction.
2. Perform a separate 60-second sustained-solve warm-up. Record start/end boundaries. Reset solver state afterward without restarting the target. A solver reset does not restore the cache state.
3. The current 200-solve warm-up control needs a duration-controlled implementation before it can satisfy step 2. Do not equate a solve count to 60 seconds without measured duration evidence.
4. Set cap 5 while idle; select the correct application arm and condition. For the with-load arm set calibrated K, verify applied K and load errors, and apply the declared settling policy.
5. Start ControlDesk measurement/recording before arming. Run the prepared schedule. If the driver only supports a batch at one level, coordinate batches according to the saved order; do not claim randomization that was not executed.
6. For every attempted solve, preserve requested/returned IDs, cap/count, status and native task timing. Retain only cap-5 results for the required fixed-work comparison; count and explain all exclusions. Record overruns rather than silently deleting them.
7. Wait for done or fault. Finalize the recorder before stopping measurement. Preserve partial recordings on faults; assign a new attempt identity to any retry.
8. Audit completeness immediately. Save observed counts, exclusions, gaps, overruns, achieved load, raw-file paths/checksums and manifest. Keep warm-up/calibration/commissioning data separate from formal observations.

## 8. Gate A analysis and report

Implement or complete gateA_process.m; its name in the requirements is not evidence that an analysis script already exists.

1. Join each result to its own controller turnaround using the validated rule. Work in documented timing units.
2. For each record and load level compute pooled-session median turnaround and 5th/95th percentiles. Plot raw curves as well as summaries.
3. For each record compute the spread: maximum minus minimum of its three per-session medians at the with-load zero-percent level, floored at the measurement resolution.
4. Condition (a): the median at 100 percent exceeds the median at with-load zero percent by strictly more than three times that spread.
5. Condition (b): between successive increasing load levels, the median does not decrease by more than the spread.
6. Pass when at least 80 percent of eligible records meet both conditions. Report fractions for (a), (b), and both separately. Report the absent-load arm separately from with-load zero percent.
7. With two days the result is provisional. With one day report medians only; no verdict. Missing observations or unexplained timing association prevent a complete result.
8. Deliver gateA_SCALEXIO_report.md, analysis code, raw logs/checksums, counts/exclusions/overruns, achieved load, plots and hardware/build/capture fingerprint. A non-pass or provisional result is a valid reported outcome.

## 9. Gate B-prime sustained-load acquisition

- [Gate B-prime implementation steps](GATE_B_PRIME_IMPLEMENTATION_STEPS.md)

Use the controller-only application, the same ten fixed library records and cap 10. No memory-load model is present. Use gateB_sustained_replay for one record per period. Keep the finite Gate A driver for Day 2.

### Build and operate the dedicated model

Use the project MATLAB session and the existing Gate A timing cache. The builder derives a separately named solver from the registered sources, checks the baseline hashes and uses the matching dSPACE GCC 14.2.0 host toolchain. It never downloads an application.

~~~matlab
build_gate_b_prime_target() % PC build and regression only
build_gate_b_prime_target(0.1,GenerateSIC=true) % provisional pilot period in seconds
% After pilot, substitute the measured scheduler-supported period
build_gate_b_prime_target(appliedPeriod_s,GenerateSIC=true)
~~~

GenerateSIC saves the Gate B period and invokes slbuild. Use a separate controller-only ConfigurationDesk application and ControlDesk experiment. Confirm the packaged solver is acados_solver_sfunction_eo_gate_sustained_min_target. Never substitute the Gate A S-function.

The model uses gateIterationCap = 10 and one exported gateBControls vector, not individual scalar control parameters. Verify target visibility before recording. Vector order is arm, abort, run ID, pilot flag, idle seconds, warm-up seconds, measurement seconds. Set controls while idle with arm low, start recording, then raise arm. Keep settings fixed. Set abort to 1 to stop. Return arm and abort to zero before rearming with a fresh ID.

- Pilot example [0 0 1 1 60 60 0] stops after warm-up. A positive final duration enables short commissioning tests in pilot mode.
- Formal example [0 0 2 0 60 60 1500] enforces durations. Increment run ID for each attempt.
- Phase 0 ready, 1 idle, 2 warm-up, 3 measured, 4 done, 5 fault. Keep recording past done for delayed native timing. Gate B uses model time. Compare it to target timestamps and task counters before accepting elapsed durations or cadence.
- Failure 2 indicates acknowledgement, validity or status, 3 unexpected ID, 4 iteration mismatch, 6 abort, 7 configuration or time violation. Preserve the failed recording.

### Commission the period and temperature capture

**2026-12-29 temperature check.** Processor temperature is unavailable through the verified setup. No CPU temperature signal was found in the 32 configured channels or the Gate B SDF/TRC. The installed ConfigurationDesk 2025-B SCALEXIO headers and public documentation reviewed did not identify a supported reader. [dSPACE confirms a Linux-based RTOS](https://www.dspace.com/en/inc/home/news/rtos-for-scalexio-systems.cfm). Target thermal-zone access remains unverified. Keep the 60 s idle phase. Unless a target CPU sensor is verified, record temperature as unavailable, omit temperature rise and report early versus late performance only under [S6](../references/requirements.md#pdf-page-40). Do not infer thermal causation.

**2026-12-29 | Temperature interface review.** The installed dSPACE Help 2025-B manuals under C:/Program Files/Common Files/dSPACE/Help 2025-B/Print document three routes. ConfigurationDeskFunctionBlockProperties.pdf, System Temperature Monitoring, lists MicroAutoBox III and MicroLabBox II. ControlDeskPlatformManagement.pdf, Board Details Properties, excludes SCALEXIO from the related platforms. dSPACEPlatformManagementAPIReference.pdf, IPmSCALEXIOHardwareInformation, lists CPU type and frequency but no temperature. No supported CPU temperature channel was identified for this setup. Keep the idle interval and mark temperature unavailable unless a hardware-specific source is verified.

1. Implement the sustained mode with complete frozen reinitialization before each solve, monotonic result identities, explicit phase boundaries and bounded termination. Verify cap/count agreement and one-solve-per-period behavior on target.
2. Identify a supported CPU thermal-zone source. Save its actual path, units and sampling rate. If unavailable, state unavailable; do not substitute an assumed temperature or clock.
3. Collect a 60-second warm-up at a safe provisional period and measure controller turnaround P99.
4. Set the sustained task period to 1.1 times that P99. Record the measured P99, requested period, supported scheduler rounding, actual applied period and resulting build identity.
5. If applying the period requires rebuilding/reloading, treat step 3 as a pilot. Recommission timing on the final build; perform fresh idle/warm-up phases for formal runs. Do not claim thermal continuity across restarts or an exact period that hardware cannot represent.
6. Freeze the period-selection policy before acquisition. Document/review deviations if final warm-up timings no longer justify the selected period. Do not silently retune during the measured interval.

### Perform each of three runs

1. Assign a run/session ID and save the selected period, ten-record order, cap, build and capture fingerprint.
2. Hold the solver idle and record temperature for one minute. Preserve the full baseline interval and compute its mean for analysis.
3. Run 60 seconds of sustained solver warm-up. Record the warm-up boundaries and verify counts/timing. Reset solver state as required by A14 without restarting the target; record the boundary.
4. Begin the measured phase, cycle records 1 through 10 at cap 10 for 25 minutes, and record all required timing/result channels and temperature. Use elapsed target time for the duration.
5. Finalize and audit the recording. Check duration, phase boundaries, record cycling, actual iterations, missing samples/IDs, task overruns and temperature coverage. Preserve invalid attempts and their reasons.
6. Repeat until three valid runs exist. The requirement specifies three runs; the separate-day rule applies explicitly to Gate A sessions. Record actual dates and starting conditions for every sustained run.

### Analyze each run

Use time zero at the beginning of the 25-minute measured phase, excluding idle and warm-up.

- Split measured data into 10-second windows. Throughput = sum(actual SQP iterations) / sum(associated controller turnaround in seconds). This is iterations per second of solver time, not iterations divided by ten seconds of wall time.
- For each valid solve, latency per iteration = controller turnaround / actual SQP iterations. Report median, P95 and P99, including early/late comparisons.
- Early window: minutes 1?3. Late window: minutes 20?25. Freeze the endpoint/bin convention in the protocol; do not adjust windows after seeing the curves.
- Ratio R = median late-window throughput / median early-window throughput. Temperature rise = mean late temperature minus mean idle baseline temperature.
- P99 percentage change = 100 times the absolute difference between late and early latency-per-iteration P99 divided by early P99. Record this convention before analysis.

| Observed result | Required interpretation |
| --- | --- |
| Temperature rise at least 10 C; R at least 0.97; P99 change below 5 percent | Thermal effects unlikely under the tested conditions |
| Temperature rise below 10 C; R at least 0.97 | Test did not heat the processor sufficiently; inconclusive |
| Temperature rise at least 10 C; R at least 0.97; P99 change at least 5 percent | Throughput stable and latency tail affected |
| R at most 0.90 | Notify the PI promptly; do not attribute to clock changes without clock evidence |
| 0.90 < R < 0.97 | Inconclusive |
| Temperature unavailable | Report early/late comparison only; do not call the intervals hot or cold |

Give each run's reading. The test reading is the one shared by at least two of three runs; otherwise report inconclusive. Deliver gateBprime_protocol.m, raw logs/manifests, one figure and gateBprime_SCALEXIO_report.md. The protocol script and report are work to implement, not artifacts created by this runbook.

## 10. Remaining S6 work outside the two target studies

The S6 assignment also requires these workstreams. Their inclusion here does not claim they are implemented.

1. Member 3: follow A11 to implement maps, OCP, online/reference solvers; perform the specified round-trip check; run training instance 1 for F1 and F4 under A6; produce the A4 row-by-row correspondence table for members 1 and 3 (hard/soft/nonlinear/absent). Deliver ocp_member3.m, flat_maps.m, results and table. The published-case comparison is optional and requires the PI-supplied case and a predeclared tolerance.
2. Loss preparation: implement the fixable-first-input reference solver of A9.9; compare sigma_u=1 references on 20 records; implement Q(u) and specified stencils in loss_tools.m; check H-tilde, g-tilde and K0 against a small unconstrained linear-quadratic problem's closed forms. This is separate from the on-hold original-log Gate A convention check.
3. Signature streams: implement stream_replay.m according to S8a, replaying logged launch states/scenes with each member's own shifted warm start. Generate streams for members 1, 2a and 3 and start the prescribed sweeps.
4. Prepare the checkpoint package: curve families, state-dependence tables, state sweep, coupling and Gate A figures; include an explicit open-issues list and the state of the A16 defaults request. The assignment's original calendar deadlines are historical; record actual completion dates.

## 11. Evidence package and handover

Keep raw data protected. Use ecu.io.dataRoot() and the project's run-directory policy; organize new scientific outputs under S6 and keep S4 input/calibration evidence linked. Do not create a second scientific-data root inside the solver cache.

For every run retain: raw MF4, enabled signal inventory/native paths, manifest, library/schedule/calibration checksums, application/build/toolchain identity, period/core/priority settings, phase boundaries, audit/exclusion/overrun tables and analysis version. Keep communication/capture overhead comparable and document any differences. Never silently pool incompatible solver variants or changed fingerprints.

Another operator must be able to locate the input library, select the application and cap, reproduce the schedule, acquire data, perform the timing join and regenerate the report from this package. Reports must state incomplete families, missing temperature, unresolved timing associations and the on-hold convention check.

## Task TODO list

### LAB PC | Collection status and order for 2026-12-29

**Gate A Day 1 collected. Today collect Gate B-prime first, then Gate A Day 2.** Analysis and reports belong to the office PC. This status panel tracks collection separately from the evidence checks below.

- [x] **DONE HERE | Gate A Day 1** collected per operator report. Office review of files, counts and no-load coverage remains open.
- [ ] **FIRST | Gate B-prime setup.** Use controller-only replay, cap 10. Verify a sustained build that cycles records 1 through 10 once per cycle, one solve per period. The checked-in finite driver cannot do this. Check the recorder, counters, temperature availability and phase markers. Save the 60-second timing pilot, set the period per section 9 and verify the applied period.
- [x] **Run 1** - 60 s idle, 60 s solver warm-up, reset, 25 min measured. Save a distinct MF4 and run manifest.
- [ ] **Run 2** - repeat all phases and document the starting condition.
- [ ] **Run 3** - repeat all phases and document the starting condition.
- [ ] **SECOND | Gate A Day 2 setup.** Restore Day 1 replay build, task period, cap 5, library, calibration and recorder settings. Document any differences, elapsed time since sustained testing and starting temperature if available. Use the saved session order and a separate 60 s warm-up and reset.
- [ ] **Day 2 controller-only arm** - 10 records x 20 repetitions = 200 measured solves.
- [ ] **Day 2 memory-load arm** - 0, 1, 2, 5, 10, 25, 50, 75 and 100 percent in scheduled order, 200 per level = 1800 measured solves. Keep K=0 separate from controller-only. Follow the planned arm order.
- [ ] **Handoff** - finalize recordings, check files and counters, save raw MF4s, settings, run IDs, timestamps, faults, checksums and manifests for the office PC.
- [ ] **DEFERRED | Gate A Day 3** - retained for the original three-day protocol. Outside the two-day campaign. Two-day results are provisional.

**OFFICE PC | Pending** - verify Day 1 and Day 2 coverage, review dry runs and calibration, audit timing and exclusions, perform Gate A comparisons and sustained analysis, and prepare reports. The detailed checklist below retains all protocol tasks. Open multi-day items do not undo the Day 1 collection milestone.

### Full protocol checklist

Use this checklist for data collection and analysis. Mark a task complete only after saving its evidence; update the progress log with the recording/build identity and remaining limitations.

### Common preparation

- [x] Prepare the ten-record F1 library on PC and verify cap-5 replay and solver variant agreement (Gate A tracker).
- [ ] Confirm the deployed library checksum and original-record map.
- [ ] Verify the selected timing solver, tunable cap and returned iteration count on the final target build.
- [x] Verify that the saved no-load application contains only the replay controller (SDF and build report).
- [ ] Confirm the downloaded application matches the intended controller-only build.
- [ ] Freeze core assignments, priorities, task periods, build identity and recorder settings.
- [ ] Make a short commissioning recording; verify required channels, timestamps, recorder membership and result-to-task-turnaround association.
- [ ] Implement and verify a 60-second warm-up; do not substitute the existing 200-solve mode without duration evidence.

### LAB PC | Gate A: no-load-model data collection

- [ ] Select the controller-only application, condition_id=0 and cap 5.
- [ ] Perform the warm-up and record its boundaries and subsequent solver reset.
- [ ] Collect 20 solves for each of the ten records: 200 planned measured solves per session.
- [ ] Full protocol (Day 3 deferred). Include this arm in all three sessions on separate days, recording the actual arm/order schedule.
- [ ] Record identities, actual iterations, solver status, native controller turnaround, task counters and overruns.
- [ ] Finalize each raw recording and save its checksum and session manifest.

### OFFICE PC | Gate A: no-load-model analysis

- [ ] Audit completeness, missing/duplicate identities, iteration-count exclusions, faults and timing alignment.
- [ ] Calculate per-record medians, P5/P95 and per-session variation.
- [ ] Retain this baseline separately from the load-model-present K=0 condition.

### Gate A: load calibration

- [x] Prepare a candidate table from 11 valid idle trials across nine levels (cal_01).
- [ ] Review achieved timings and decide whether any levels need repeat trials.
- [ ] Keep the controller idle and calibrate K for nominal levels 0, 1, 2, 5, 10, 25, 50, 75 and 100 percent.
- [ ] Record achieved load-task turnaround, applied K, load errors and overruns; aim at approximately 0.9 ms at the 100-percent level.
- [ ] Review achieved deviations and freeze the calibration table with hardware/build identity and raw checksums.

### LAB PC | Gate A: with-load data collection

- [x] Record and audit the earlier K=0 dry run with the load model present (rec1_004, 200 unique pairs).
- [ ] Audit gateA_dryrun_load100_K260000.mf4 for actual K, solver results, timing and overruns before deciding whether to repeat it.
- [ ] Collect and audit a separate controller-only dry run and complete the three-condition report.
- [ ] Select the application containing controller and memory-load processes; set cap 5.
- [ ] Prepare and freeze the randomized/counterbalanced record-by-level schedule and application-arm order.
- [ ] Perform the required warm-up before each session and record/reset boundaries.
- [ ] Collect 20 solves per record at each of nine levels: 1800 planned measured solves per session.
- [ ] Full protocol (Day 3 deferred). Repeat over three separate days, with the separate no-load-model arm included each day: 2000 planned measured solves per session in total.
- [ ] Capture controller outcomes/native timing and load settings/native timing together with the required identities.
- [ ] Finalize and checksum recordings; audit counts, faults, overruns, duplicate/missing identities and actual iteration counts.

### OFFICE PC | Gate A: comparisons and final analysis

- [ ] Compare no-load-model against load-model-present at K=0 for each record.
- [ ] Compare the no-load-model baseline against each loaded level.
- [ ] Keep these baseline comparisons separate from the formal decision rule, which uses with-load zero percent and increasing load levels.
- [ ] Join each solver result to its associated native controller turnaround using the commissioned rule.
- [ ] Plot raw per-record turnaround curves with medians and P5/P95 and report achieved load at every level.
- [ ] Calculate per-record session spread, sensitivity and monotonicity conditions; report fractions satisfying each condition and both.
- [ ] Apply the 80-percent criterion only with the required evidence; report provisional/incomplete results explicitly.
- [ ] Produce gateA_process.m, figures, count/exclusion/overrun tables and gateA_SCALEXIO_report.md.

### LAB PC | Sustained-load test: preparation

- [x] Implement continuous cycling and frozen initialization. Two PC cycles passed. Verify target cadence separately.
- [ ] Use the controller-only application with cap 10; verify actual executed counts.
- [ ] Establish CPU-temperature capture and its source/rate, or document temperature as unavailable.
- [ ] Measure warm-up turnaround P99 and configure task period = 1.1 times P99; record scheduler rounding and actual applied period.
- [ ] Verify the final build, period, one-solve-per-period behavior, timing association and recorder settings.
- [x] Implement idle, warm-up and measured boundaries and 25-minute termination. Synthetic clock test passed.

### LAB PC | Sustained-load test: data collection

- [ ] Assign a run identity and freeze the ten-record order, period, cap and build/capture manifest.
- [ ] Record 60 seconds of idle temperature before warm-up.
- [ ] Perform 60 seconds of solver warm-up and record/reset boundaries.
- [ ] Record 25 minutes of sustained replay with identities, actual iterations, status, native turnaround, task counters, overruns and temperature where available.
- [ ] Finalize and checksum each raw recording; preserve partial/failed attempts and reasons.
- [ ] Complete three runs with documented dates and starting conditions.

### OFFICE PC | Sustained-load test: analysis

- [ ] Audit duration, phase boundaries, record cycling, actual counts, missing samples/IDs, faults and overruns.
- [ ] Calculate throughput in 10-second windows as total iterations divided by total associated solver-task turnaround in seconds.
- [ ] Calculate latency per iteration and its median, P95 and P99.
- [ ] Compare minutes 1?3 against minutes 20?25 using predeclared endpoint/bin conventions.
- [ ] Calculate late/early median-throughput ratio, early/late latency P99 change and temperature rise above idle.
- [ ] Classify each run using the prescribed thresholds; determine whether at least two of three runs share a reading.
- [ ] Report temperature unavailability and inconclusive cases explicitly; notify the PI if throughput ratio is at most 0.90.
- [ ] Produce gateBprime_protocol.m, raw/audit tables, one figure and gateBprime_SCALEXIO_report.md.

### Final evidence and remaining S6 deliverables

- [ ] Preserve raw recordings, checksums, manifests, frozen schedules and calibration evidence under the project data-root policy.
- [ ] Save completeness/exclusion/overrun tables and analysis-code versions; separate incompatible build/instrumentation series.
- [ ] Complete the member-3 implementation, round-trip checks, F1/F4 training runs and constraint-correspondence table described in section 10.
- [ ] Complete the loss-study preparation, linear-quadratic checks, signature-stream work and checkpoint package described in section 10.
- [ ] Keep the original-log Gate A convention check explicitly on hold until separately authorized and completed.
- [ ] Update this runbook, progress log and evidence links after each verified task.

## 12. Progress checklist and log

Change a checkbox only after recording evidence. Add dated entries below with action, files/build identity, verification, limitations and next step. Update this guide during subsequent work; do not rewrite failed attempts as successes.

- [x] S6 procedure written from A14 and S6 requirements.
- [x] Ten-record F1 library and earlier commissioning evidence located.
- [x] Tunable cap implemented in source/model; default 5 and bounds checked on PC.
- [ ] Rebuild/reimport after cap change and cache relocation; verify ControlDesk parameter access.
- [x] Create the controller-only application and ControlDesk experiment and inspect the saved setup.
- [ ] Commission the controller-only application and recorder on target.
- [ ] Complete/freeze calibration, hardware/build manifest and remaining S4 dry-run arms.
- [ ] Implement/verify 60-second warm-up and Gate A schedule coordination.
- [ ] Validate required recorder membership and timing association on the final build.
- [ ] Full protocol (Day 3 deferred). Complete Gate A sessions on three days and produce gateA_process/report outputs.
- [ ] Implement sustained cycling, timing/temperature capture and period selection.
- [ ] Complete three 25-minute sustained runs and Gate B-prime analysis/report.
- [ ] Complete/verify member 3, loss preparation, streams and checkpoint package.

| Date | Progress and verification | Next step |
| --- | --- | --- |
| 2026-12-29 | Located active GateA_workload experiment; it includes the memory-load model. No separate controller-only setup found in inspected locations. | Create the no-load application arm using the existing replay model. |
| 2026-12-29 | Relocated ECUControl cache and updated active source/manifests/search paths; timing MEX resolves from the new location. No target rebuild/deployment claimed. | Regenerate SIC packaging and verify final dependencies. |
| 2026-12-29 | Added gateIterationCap to gateA_target_replay and optional driver argument. Runtime clamp/round, latched metadata and returned-count validation implemented; diagram update and synthetic checks passed. | Rebuild target and verify live parameter binding. |
| 2026-12-29 | Created this runbook. Flagged 200-solve versus required 60-second warm-up and finite versus sustained-driver gaps. No formal S6 acquisition performed by this documentation task. | Commission the changed cap interface, then implement/verify the missing protocol controls. |

2026-12-29 no-load setup inspection: ConfigurationDesk Application_002_No_Load_Model SDF contains one DSRTPC section and only gateA_target_replay.trc. Its build description lists only the replay model. Active ControlDesk project directory is GateA_workload_No_Load; saved experiment references Application_002_No_Load_Model.sdf and no gateA_memory_load entries. The active project has unsaved changes, so saved-file inspection alone does not explain every currently displayed tree node or prove the downloaded binary identity.

2026-12-29: Added the Task TODO list covering each test?s preparation, data collection, analysis and evidence packaging, including the explicit Gate A no-load-model versus K=0 and loaded-level comparisons. Checklist addition does not mark measurements or analyses complete.

2026-12-29 status review. The GateA_workload and GateA_workload_No_Load experiment folders contain identical copies of gateA_dryrun_load100_K260000.mf4 (SHA-256 a5b9aba4ce62a58715334d1b4ca51a91be78a1163cf525ee74c52795e42ec775). Count this as one candidate pending channel validation. It provides no independent controller-only evidence.

2026-12-29 operator update. Lab collection only. Gate A Day 1 reported collected. Collect three sustained runs before Day 2. Office PC handles analysis. Retain Day 3 as deferred.

- 2026-12-29 [Detailed sustained implementation plan](../exec-plans/active/gate-b-prime-sustained-2026-12-29.md). Driver and generated reset paths inspected. Implementation and commissioning remain open.

2026-12-29 Gate B host checks. Twenty consecutive cap-10 Simulink solves matched Gate A on checked numerical outputs. Synthetic 100 ms driver test produced 600 warm-up and 15000 measured hits. No target run.

2026-12-29 pilot review. GateA_workload_Sustained_Load_Test/Experiment_001/Measurement Data/rec1_004.mf4 (SHA256 33e93536705b831862311c1d2d8e76ae68e40aeb0597281d54849448995efd80). After rearm, 600 consecutive valid IDs in order, 60 per record at 10 iterations, status 2, done, no driver fault. Active 60 model seconds took 77.913 recorder seconds with 180 overruns. Next-sample turnaround exceeded solver time by 33 to 45 microseconds. P99 110.0267 ms gives 121.0294 ms requested. Confirm scheduler rounding and repeat short commissioning without overruns before formal runs. Formal collection remains open.

2026-12-29 | Run 2 pilot, rec1_006_50ms_turnaround_measurement.mf4 (SHA256 775df4bf87d30ad30320c19f9af44c802a12668d7836b7d93204f35bcbc8b16e). Exclude initial fault 7 before rearm at 2 s. All 1200 valid solves in order, 120 per record, cap and count 10, status 2, done. Active 60 model seconds took 137.9142 recorder seconds. All 1200 exceeded 50 ms, 360 exceeded 100 ms, overrun counter increased by 1560. Next-sample native turnaround median 94.8332 ms, P99 109.8284 ms, maximum 109.9362 ms. Requested period 120.8112 ms, proposed 121 ms if whole milliseconds. Verify scheduler and repeat commissioning at the applied period. No formal run claimed.

2026-12-29 | Run 3 commissioning passed at 121 ms. gateBprime_121ms_commissioning.mf4 (SHA-256 e975f8a2038c0b38cb0b2340bdb31118905286fceffb3e475cda967c8890172d). 496 consecutive valid cap-10 solves, all status 2, correct IDs and cyclic order, done, zero faults or overruns. Idle and active phases each lasted 60.016 model seconds. Recorder timestamp intervals varied, while task counters advanced by one and active model steps were 121 ms. Next-sample native turnaround exceeded solver time by 37.9 to 65.8 us. Median 92.099 ms, P95 109.490 ms, P99 110.034 ms, maximum 110.326 ms. Keep the B50-derived 121 ms setting for formal runs. The confirmation P99 times 1.1 is 121.037 ms. Temperature unavailable. Formal runs pending.

2026-12-29 | Formal Run 1 verified. gateBprime_run01.mf4, SHA-256 31d39725754a4011585b054e4f4aedc3dfcbf317da7dd84d6796178b647b9bc9. Select run_id 4, pilot_mode 0, phase 3 for analysis. Exclude initial pilot 3 tail. At 121 ms, 496 warm-up and 12,397 measured solves, 10 iterations each, correct cyclic order, consecutive IDs and task counters, zero faults and overruns, done. Next-sample timing confirmed. All commissioning channels plus TaskClock/Out1. Preserve this set for runs 2 and 3. Office analysis pending.
