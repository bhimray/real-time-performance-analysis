# S6 | SCALEXIO solver timing study

**Evidence through 2026-12-29** ? [Lab procedure](S6_SCALEXIO_PROCEDURE.md) ? [S6 specification](../references/requirements.md#pdf-page-39) ? [A14 harness](../references/requirements.md#pdf-page-26)

**Current finding.** All 1,200 cap-10 solves in the 50 ms pilot exceeded the scheduled period. The 99th percentile of native task turnaround was 109.828 ms. The **121 ms** commissioning run completed with zero overruns. The pilot measures fixed replay work. It cannot establish thermal behavior, closed-loop performance or the effect of background load.

## 1. Questions and evidence

| Study | What changes | What stays fixed | Evidence available | Conclusion status |
|---|---|---|---|---|
| Gate A | Background memory traffic and presence of load task | Ten F1 records, cap 5, timing solver | Calibration and commissioning evidence. Operator reports Day 1 collected | Await Day 2 and office audit. Two days give a provisional result |
| Gate B-prime | Time under sustained execution | Same records in cyclic order, cap 10, no load task | Two period pilots and 121 ms commissioning | Period selection only. Run 1 verified, runs 2 and 3 pending |

**Collection order:** commission the selected period, acquire three sustained runs, restore Day 1 settings, collect Gate A Day 2, then transfer evidence to the office PC. Day 3 remains deferred. Lab calculations support acquisition decisions. The office PC owns final analysis and reporting.

## 2. Data and setup

- **Input library.** Ten eligible frozen S4 F1 training records, five active and five inactive. Source artifacts are gate_a/library/gate_a_library.mat and target_library/gate_target_library.mat. Record numbers below are replay slots. Attach the original job map, activity labels and deployed payload checksum before publication.
- **Workload.** Restore each record's parameters, initial and nonlinear bounds, X, U, pi, lam and both slack guesses. Keep the five-state, N40, physical-input baseline. See [baseline deviations](../references/implementation-baseline-and-deviations.md). No previous solution feeds the next record.
- **Platform.** MATLAB/Simulink R2024b, acados timing variant without full iterate storage, ConfigurationDesk, SCALEXIO and ControlDesk MF4. Record the target CPU, cache size, core assignments, priorities, timer resolution, binary hashes, recorder raster and temperature source per build. These details remain unverified unless a manifest is linked.
- **Implementation choice.** Separate Gate B-prime wrapper and model preserve the Gate A build. Gate B-prime resets and solves in one activation. Host GCC 8.1 produced numerical differences. Matching Gate A's dSPACE GCC 14.2.0 restored exact agreement on checked outputs over 20 PC solves. This is a host regression check. [Implementation evidence](../exec-plans/active/gate-b-prime-sustained-2026-12-29.md)

| Configuration | Gate A | Gate B-prime |
|---|---|---|
| Model | gateA_target_replay plus optional gateA_memory_load | gateB_sustained_replay |
| Application | Application_001 or Application_002_No_Load_Model | Application_002_sustained_load_test |
| Selection | Saved randomized or counterbalanced schedule | Record 1 through 10, repeat |
| Timing | Separate reset and solve hits | One launch per active hit, reset included |
| Primary measure | Native controller task turnaround | Native controller task turnaround |

## 3. How an observation is recorded

~~~text
Freeze build, record map, settings and run ID
  -> start MF4 before arm -> raise arm -> record phase boundaries
  -> select frozen record -> reset -> restore payload -> set cap -> solve
  -> publish record, solve ID, result ID, actual iterations and status
  -> capture native timing, call counter and overrun counter
  -> repeat until done or fault -> capture final timing sample
  -> finalize MF4 -> hash raw file -> save manifest and exceptions
~~~

1. Segment each attempt by arm, phase and run ID. Keep earlier faults and retries in the evidence log. A stale done flag at file start does not certify a new run.
2. Match launch and valid result IDs. Check requested versus returned record, reset acknowledgement, actual iterations, status, missing IDs and cycle order. Keep a count and reason for each exclusion.
3. Resolve channels by full path. MF4 column order differed across pilots. For these pilots, valid result at sample i pairs with Periodic Task 1 turnaround at i+1. The paired turnaround exceeded solver_time_s by 33 to 45 microseconds in B100 and 33 to 65 microseconds in B50. Recheck alignment after any build or recorder change. Flag counter jumps and verify the final pair.
4. Preserve both clocks. Model time drives the phases. Recorder timestamps measure elapsed wall time. Overruns can make 60 model seconds take substantially longer. Calculate the overrun increase from counter differences and count deadline misses separately.
5. Also capture native load-task timing, applied K and load errors for Gate A. Capture CPU thermal-zone path, units and sample rate for sustained runs when available. Mark unavailable explicitly.

## 4. Gate A | Isolate the effect of background traffic

Run a separate 60-second warm-up, reset without restarting the target, then execute the saved schedule. Keep the controller and 1 ms memory-load task on separate cores. Record actual placement and order. For each condition collect 20 cap-5 solves per record. Count and exclude attempts that execute a different number of iterations.

| Arm per day | Purpose | Planned solves |
|---|---|---:|
| Controller only | Baseline without the memory-load process | 200 |
| Load task present, K = 0 | Quantify the cost of having the process present | 200 |
| Eight nonzero levels | Measure the response to increasing traffic | 1,600 |
| Total | 10 records across 10 conditions | 2,000 |

**Calibration.** With the controller idle, vary K, the number of cache lines written per activation in a 64 MiB buffer. Use the final five seconds of common coverage. Eleven valid trials yielded the following [nine candidates](../../data/S4/F1/gate_a/calibration/cal_01/README.md). The achieved values describe the load task, not controller latency. Review deviations before freezing K.

| Nominal load (%) | K | Target (us) | Measured median (us) | Error (%) |
|---:|---:|---:|---:|---:|
| 0 | 0 | 0 | 0.818 | n/a |
| 1 | 2500 | 10 | 9.723 | -2.77 |
| 2 | 5100 | 20 | 18.577 | -7.12 |
| 5 | 13100 | 50 | 46.086 | -7.83 |
| 10 | 26400 | 100 | 92.553 | -7.45 |
| 25 | 66400 | 250 | 230.731 | -7.71 |
| 50 | 133000 | 500 | 464.928 | -7.01 |
| 75 | 200000 | 750 | 699.277 | -6.76 |
| 100 | 260000 | 900 | 907.726 | 0.86 |

**Commissioning evidence.** Gate A K = 0 produced 200 unique record/repetition pairs at cap 5, controller overrun increase 80 and maximum observed turnaround 53.79546 ms. [Gate A evidence tracker](../../scripts/s4/gate_a/DELIVERABLES.md). The 100% dry-run file needs validation. Matching copies in two project folders count as one recording. Confirm independent controller-only coverage.

**Office analysis.** Plot per-record median and P5/P95 against achieved load. Compare controller-only against K = 0 and each loaded level separately. For the formal rule, pool sessions at each nominal level. Define spread as the range of session medians at K = 0, floored by timer resolution. Test whether the 100% median exceeds the 0% median by more than three spreads and whether every successive drop is at most one spread. Report both fractions separately and jointly. At least 80% must satisfy both. One day supports medians only. Two days support a provisional reading.

| Office result | Day 1 | Day 2 | Pooled |
|---|---|---|---|
| Accepted / attempted, exclusions and overruns | Audit pending | Pending | Pending |
| Controller-only vs K = 0 by record | Pending | Pending | Pending |
| Sensitivity / monotonicity / both | Requires multiple days | Requires multiple days | Pending |

## 5. Gate B-prime | Choose the sustained period

The initial 100 ms pilot was an exploratory engineering choice to reduce overruns. S6 specifies the period calculation and leaves the initial pilot period open. We repeated the pilot at the controller's 50 ms period for direct comparison and selected that recording for calibration. Neither pilot changes the NMPC prediction grid.

| Measured quantity | B100 | B50 |
|---|---:|---:|
| Model period (ms) | 100 | 50 |
| Accepted solves / per record | 600 / 60 | 1,200 / 120 |
| Actual iterations on every solve | 10 | 10 |
| Active model time (s) | 60 | 60 |
| Active recorder time (s) | 77.913 | 137.914 |
| Turnaround minimum (ms) | 78.608 | 78.596 |
| Turnaround median (ms) | 94.856 | 94.833 |
| Turnaround P99 (ms) | 110.027 | 109.828 |
| Turnaround maximum (ms) | 110.280 | 109.936 |
| Solves over period | 180 / 600 | 1,200 / 1,200 |
| Overrun counter increase | 180 | 1,560 |

Both completed segments cycled correctly and returned status 2 at the cap. Status 2 alone does not establish convergence. B50 began with a fault 7 before rearm at about 2 s. Exclude that initial segment. The completed attempt had no driver fault. All 1,200 solves exceeded 50 ms and 360 exceeded 100 ms, explaining why the counter increase exceeds the number of solves.

### Which records account for the longest turnarounds?

B50 native task turnaround in milliseconds. Each row has 120 observations.

| Slot | Median | P95 | Maximum | Above 100 ms |
|---:|---:|---:|---:|---:|
| 1 | 88.313 | 88.591 | 88.757 | 0 |
| 2 | 88.245 | 88.492 | 88.755 | 0 |
| 3 | 78.722 | 78.884 | 78.998 | 0 |
| 4 | 91.689 | 91.974 | 92.179 | 0 |
| 5 | 87.623 | 87.877 | 88.063 | 0 |
| 6 | 105.112 | 105.444 | 105.822 | 120 |
| 7 | 102.439 | 102.757 | 102.941 | 120 |
| 8 | 109.536 | 109.876 | 109.936 | 120 |
| 9 | 98.425 | 98.722 | 98.999 | 0 |
| 10 | 97.655 | 98.089 | 98.224 | 0 |

**Finding.** Slots 6, 7 and 8 account for all 360 observations above 100 ms. Equal SQP counts still produce different task durations. Preserve all ten records and their order in the sustained test.

**Decision.** MATLAB prctile on aligned B50 turnaround gives 109.828373 ms at P99. The [S6 rule](../references/requirements.md#pdf-page-40) gives 1.1 x 109.828373 = **120.8112 ms**. Round upward to **121 ms** if whole milliseconds are supported. Record the actual applied period. The pilot mean of 94.820 ms divided by 121 ms suggests about 78% average task occupancy. The P99 rule does not guarantee 90% average utilization. Verify on target before formal collection.

### Commissioning result

2026-12-29 | Run 3 commissioning passed at 121 ms. gateBprime_121ms_commissioning.mf4 (SHA-256 e975f8a2038c0b38cb0b2340bdb31118905286fceffb3e475cda967c8890172d). 496 consecutive valid cap-10 solves, all status 2, correct IDs and cyclic order, done, zero faults or overruns. Idle and active phases each lasted 60.016 model seconds. Recorder timestamp intervals varied, while task counters advanced by one and active model steps were 121 ms. Next-sample native turnaround exceeded solver time by 37.9 to 65.8 us. Median 92.099 ms, P95 109.490 ms, P99 110.034 ms, maximum 110.326 ms. Keep the B50-derived 121 ms setting for formal runs. The confirmation P99 times 1.1 is 121.037 ms. Temperature unavailable. Formal runs pending.

## 6. Sustained runs | Evidence still needed

**2026-12-29 temperature check.** Processor temperature is unavailable through the verified setup. No CPU temperature signal was found in the 32 configured channels or the Gate B SDF/TRC. The installed ConfigurationDesk 2025-B SCALEXIO headers and public documentation reviewed did not identify a supported reader. [dSPACE confirms a Linux-based RTOS](https://www.dspace.com/en/inc/home/news/rtos-for-scalexio-systems.cfm). Target thermal-zone access remains unverified. Keep the 60 s idle phase. Unless a target CPU sensor is verified, record temperature as unavailable, omit temperature rise and report early versus late performance only under [S6](../references/requirements.md#pdf-page-40). Do not infer thermal causation.

**2026-12-29 | Temperature interface review.** The installed dSPACE Help 2025-B manuals under C:/Program Files/Common Files/dSPACE/Help 2025-B/Print document three routes. ConfigurationDeskFunctionBlockProperties.pdf, System Temperature Monitoring, lists MicroAutoBox III and MicroLabBox II. ControlDeskPlatformManagement.pdf, Board Details Properties, excludes SCALEXIO from the related platforms. dSPACEPlatformManagementAPIReference.pdf, IPmSCALEXIOHardwareInformation, lists CPU type and frequency but no temperature. No supported CPU temperature channel was identified for this setup. Keep the idle interval and mark temperature unavailable unless a hardware-specific source is verified.

Use controller-only replay at cap 10. Retain the commissioned 121 ms period. Check actual wall duration, consecutive task counters, thermal logging and timing alignment. Run three independent recordings. For each, record 60 s idle, 60 s warm-up, reset without restart, then 25 min of cyclic replay. Preserve starting temperature and time between runs.

| Run | MF4 / applied period | Count / overruns | Early / late throughput | Ratio | P99 change | Temperature rise | Reading |
|---|---|---|---|---|---|---|---|
| 1 | gateBprime_run01.mf4 / 121 ms | 12,397 / 0 | Pending | Pending | Pending | Pending | Pending |
| 2 | Pending | Pending | Pending | Pending | Pending | Pending | Pending |
| 3 | Pending | Pending | Pending | Pending | Pending | Pending | Pending |

- For each 10 s window, divide total executed iterations by summed associated task turnaround in seconds. Report latency per iteration as turnaround divided by actual iterations, with median, P95 and P99.
- Compare minutes 1 to 3 against 20 to 25. Freeze bin endpoints before viewing curves. Compute late/early median throughput, absolute relative P99 latency change and late mean temperature minus idle mean.
- Apply the [S6 interpretation rules](S6_SCALEXIO_PROCEDURE.md#9-gate-b-prime-sustained-load-acquisition) to each run. Require agreement in at least two of three runs. Without temperature, report early versus late performance only.
- Presentation figures pending office analysis: Gate A per-record curves with uncertainty bands and achieved load, plus sustained throughput, tail latency and temperature against time with phase boundaries.

## 7. Recording register and update history

Raw paths below are relative to the project parent. Both pilot files are under GateA_workload_Sustained_Load_Test/Experiment_001/Measurement Data/. Identify files by checksum because recording numbers recur across experiments.

| ID | Current filename | SHA-256 |
|---|---|---|
| B100 | rec1_004_10ms_turnaround_calibration.mf4 | 33e93536705b831862311c1d2d8e76ae68e40aeb0597281d54849448995efd80 |
| B50 | rec1_006_50ms_turnaround_measurement.mf4 | 775df4bf87d30ad30320c19f9af44c802a12668d7836b7d93204f35bcbc8b16e |

B100 was originally reported as rec1_004.mf4. The current filename says 10ms. Its checksum matches the original and recorded elapsed model time advances by 0.100 s per active hit. Gate A's separate K = 0 file is GateA_workload/Experiment_001/Measurement Data/rec1_004.mf4.

| Date | Evidence or decision | Next action |
|---|---|---|
| 2026-12-29 | Rechecked both pilot MF4s. B50 is the selected calibration basis. Day 1 Gate A collection is operator-reported. | Commissioning passed. Collect sustained runs before Day 2 |

After each milestone append the date, file ID, checksum, build and settings, method, counts, exception handling, result, decision rationale and next action. Keep prior observations when a decision changes. Add office results only with a reproducible analysis reference. Track other S6 workstreams in [section 10 of the procedure](S6_SCALEXIO_PROCEDURE.md#10-remaining-s6-work-outside-the-two-target-studies).

2026-12-29 | Formal Run 1 verified. gateBprime_run01.mf4, SHA-256 31d39725754a4011585b054e4f4aedc3dfcbf317da7dd84d6796178b647b9bc9. Select run_id 4, pilot_mode 0, phase 3 for analysis. Exclude initial pilot 3 tail. At 121 ms, 496 warm-up and 12,397 measured solves, 10 iterations each, correct cyclic order, consecutive IDs and task counters, zero faults and overruns, done. Next-sample timing confirmed. All commissioning channels plus TaskClock/Out1. Preserve this set for runs 2 and 3. Office analysis pending.
