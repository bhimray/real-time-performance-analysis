# Gate A deliverable tracker

Updated: 2026-12-18. Scope: **Family 1 only**, retained five-state/N40/physical-input baseline. S4 prepares the library, application, calibration and dry run; S6 performs the full experiment and report. This is not a completion certificate for all S4 dataset/analysis tasks or families F2–F4.

## S4 preparation: current evidence

| Deliverable | Status | Evidence / remaining work |
| --- | --- | --- |
| Frozen eligible F1 library and port payloads | Done (PC) | 10 training records, 5 active/5 inactive; cap-5 usable replay. gate_a/library/gate_a_library.mat and target_library/gate_target_library.mat. Exact deployed payload/build identity still needs a manifest. |
| PC batch | Passed | 10 records, five iterations/status 2; pc_batch_sim_20261217_193955_963. |
| Solver variants, cap port and switching | Passed (PC) | Full/no-iterate final X/U/pi/lam/sl/su exactly match on 10 records; actual S-function cap tests and stable first 27 ports checked. See SOLVER_VARIANTS.md and variant_validation. |
| Armed replay and separate 1 ms load model | Operational on target | Two application processes; user reported build/download success, subsequent MF4 confirms replay/load execution. Source models gateA_target_replay.slx and gateA_memory_load.slx. |
| Linux source/dependency registration | Operational build evidence | Build/download and acquisition succeeded. Exact archive/source/binary hashes remain to be captured; not a fully frozen build certificate. |
| ConfigurationDesk project | Built/downloaded; packaging pending | Project_001_GATE_A_PREP/Application_001. Preserve project, build results and actual deployed identity. |
| Target cap/count and recorder coverage | Verified commissioning | rec1_004: 200 unique record/repetition pairs, 20 per record, cap=actual iterations=5/status 2. All nine channels missing in rec1_003 were present. See standalone rec1_004 audit below. |
| Native task-turnaround association | Verified for rec1_003 capture | Next recorded sample, counter increment exactly 1 for all 200 results. Recheck association after relevant build/capture changes; do not infer universal mapping. |
| Load calibration | Nine-level measured table prepared; freeze pending | 11 valid idle trials in calibration/cal_01; paths, hashes, last-five-second windows and achieved timings saved. Levels 2–75% are about 7% below nominal targets. Review achieved values before freezing. |
| Dry run: load model present, K=0 | Recorded and checked | rec1_004 covers all 10 records, 20 repeats each. Commissioning, not a full study session. |
| Dry run: nominal 100% load | Pending | Idle K=260000 calibration is not a solver dry run. No verified 100%-load replay MF4/report saved yet. |
| Dry run: load model absent | Pending / deferred by user | Requires application without load process. K=0 with load model present is not a substitute. No separate build/acquisition currently requested. |
| Three-condition dry-run report | Incomplete | Zero-load evidence exists; 100%-load and absent-load conditions outstanding. Preserve all raw files and exclusions. |
| 20-record original-log convention addendum | On hold by user | Required by S4; original records lack genuine SQP iterates. Fresh full/no-iterate replay comparison is not a substitute. |
| Processor/cache, core/task and build manifest | Pending documentation | Confirm hardware/LLC, controller/load/service core mapping, periods/priorities, selected solver, binary/source/library hashes and recorder settings. Do not assume hardware identity from IP address. |
| Professor load-code traceability | Partial | docs/wsload reference retained; target fixed-K adaptation documented. Final reference/port source hashes remain to be packaged. |
| Capture overhead / timer resolution | Pending verification | Record method and findings; operational acquisition does not establish overhead or native resolution. |
| Reproduction/handover package | Partial | Code/models, library, PC evidence, target audits and calibration exist; final project/build manifests, remaining dry-run evidence and certificate addendum outstanding. |

## S6 experiment: separate from S4 preparation

| Deliverable | Status |
| --- | --- |
| Frozen full-study randomized schedule and per-session manifests | Pending |
| Separate 200-solve untimed warm-up and reset evidence | Pending |
| Full acquisition over three separate days | Pending; commissioning/calibration do not count as completed sessions |
| Completeness/exclusion tables and Gate A statistical report/verdict | Pending |

For the current 10-record library, the planned full protocol has 2,000 measured solves/session (nine load levels plus absent-load arm, 20 repeats), 6,000 over three sessions. This is S6 scope.

## Next action

Review/freeze calibration and validate the 100%-load dry-run recording when supplied. Keep absent-load dry run deferred and convention check on hold. Capture hardware/build/recorder metadata before claiming a reproducible final package. Do not rerun passed PC checks for documentation-only edits.

## Evidence and limits

- Preserve raw MF4 files; derived tables reference source paths and SHA256 hashes.
- rec1_003 and rec1_004 audits apply to their specific files and captures.
- Controller overruns are reported, not silently excluded or used to change settings.
- No full four-family S4 completion, Gate A verdict or full numerical-conformance claim.
- Earlier update entries below are chronological history; this current table supersedes their old pending/next-task statements.

## Evidence locations

- [rec1_003 audit](../../../data/S4/F1/gate_a/dry_run/commission_rec1_003/README.md)
- [rec1_004 audit](../../../data/S4/F1/gate_a/dry_run/commission_rec1_004/README.md)
- [Calibration table and method](../../../data/S4/F1/gate_a/calibration/cal_01/README.md)
- [Detailed plan](../../../docs/exec-plans/active/gate-a-completion-2026-12-17.md)
- [Solver variants](SOLVER_VARIANTS.md)
- [Signal contract](target/SIGNAL_CONTRACT.md)
- [Target guide](target/README.md)
- [Requirements](../../../docs/references/requirements.md): S4 Gate A preparation, A14 and S6.

## Update log

- 2026-12-17: Initial evidence-based tracker created. No target build, calibration or measured Gate A session marked complete. Convention validation remains on hold.

### Target commissioning evidence: rec1_003
200 valid target solves, IDs 1..200, 20 per record, five iterations/status 2 throughout; no driver fault, done=1, condition=1 and K=0. Repeat commands identical within each record. Native controller task has 79 overruns; load task zero. Observed task-turnaround association is next recorded sample, with counter increment 1 in all 200 cases. Nine contract channels and session/build provenance remain missing; mark acquisition/timing association partially commissioned, not full logging or Gate A completed. Audit: data/S4/F1/gate_a/dry_run/commission_rec1_003/README.md. Original MF4 retained outside the repository; its checksum is in the audit.

rec1_004.mf4: all nine previously missing channels now present. 200 valid solves, 200 unique record/repetition pairs, 20 per record, cap=iterations=5/status=2, done=1, busy=0, failure_reason=0. Condition=1, K=0, buffer=64 MiB, load initialization/step statuses zero. Controller overrun delta80, max observed task turnaround53.79546ms; load overrun delta0. Recorder coverage commissioning advanced; calibration/nonzero load and formal sessions remain pending. Raw source: GateA_workload/Experiment_001/Measurement Data/rec1_004.mf4.

K=0 idle baseline accepted: load_000pct_K000000_trial02.mf4; Arm/busy/result_valid=0, K=0, load errors=0, no load overruns/gaps. Last-five-second summary and source checksum saved under data/S4/F1/gate_a/calibration/cal_01. Other eight levels and calibration fingerprint remain pending.

2026-12-18: Consolidated 11 idle load trials and nine nominal-level measured candidates in data/S4/F1/gate_a/calibration/cal_01. All trials pass idle/error/overrun/sample checks. Levels 2 through 75 percent measure about 7 percent below target; exact-target review, hardware fingerprint and calibration freeze pending. Raw MF4 unchanged.

2026-12-18 user decision: S4 Gate A dry run with the load model ABSENT is PENDING / deferred. No separate no-load application build or acquisition is requested now. K=0 with the load model present does not satisfy this condition. No no-load dry-run result is claimed.

2026-12-18 documentation reconciliation: current status table refreshed; S4/S6 separated; rec1_004 audit added. No new simulation, target deployment or acquisition.
