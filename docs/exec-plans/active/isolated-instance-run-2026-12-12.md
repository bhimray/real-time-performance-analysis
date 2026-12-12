# Isolated JSON-to-ModelDesk mapping and single run — 2026-12-12

## Purpose and scope
Implement the user-requested automation_isolated_run tools. JSON is the source of
truth; logical ego station remains 0, while native ModelDesk station starts at
25 m. Preserve scenario seeds/definitions and the five-state/N40/physical-input
baseline (DEV-01/02/03). Apply the origin once at the adapter boundary. No solver,
model, dictionary or scientific-kernel change is authorized or made here.

## Plan and acceptance
1. Inspect installed ModelDesk APIs read-only; retain existing project/template.
2. Add an isolated mapper (preview or UI-only apply) and a one-run orchestrator.
3. Convert all station/speed/heading values explicitly and verify native readbacks.
4. Reuse recorder/reset/AURELION/wait/storage helpers. Respect application/channel/
   mode/coordinate commissioning gates and the shared campaign lock.
5. Test pure invariants, fake native edits and one complete fake acquisition.
6. Install, run both previews without device calls, and document native limits.

## Progress and discoveries
- MATLAB MCP connected to R2024b. Inspected ModelDesk 25.2 existing Family1 APIs:
  ManeuverControl.ManeuverState; profile Activate/AvailableElements; condition
  Add/Remove/Item; fellow Segments.Append; sequence and lane scalar properties.
- Existing dedicated template: one ego maneuver/sequence, lead Fellow1 with three
  segments, Fellow2 with two; one road with two lane sections, center+adjacent lane.
- Existing lead StopWithin behavior is distance-controlled. New mapper uses signed
  constant acceleration for initial_speed/abs(acceleration) seconds, then a fourth
  zero-speed segment, matching ecu.scenario.obstacle_states without reversing.
- The instance creator stays unchanged because its local coordinate contract is
  already correct. Native ego/fellow stations are all origin+JSON station. Controller
  ego/fellow signals must both remain absolute road station; local logging conversion
  is documented in the run manifest, not silently inserted into the controller.

## Decisions and recovery
- map_instance_2_modeldesk.py applies UI edits by default; --preview is connection-free.
  It does not Save/Download/Reset/Start. A failed apply records possible partial edits;
  reload a preserved template after inspection. Automatic rollback is not claimed.
- run_single_isolated_run.py previews by default. --run opts into one recorded
  maneuver, only after required machine declarations and native preflight pass.
- Preserve raw MF4 attempts, use explicit attempt numbers, share campaign.lock,
  retain failed-state evidence and report unknown target state if cleanup fails.
- Preserve other-family controller data and safety geometry; refuse mismatches.
- Other families and unverified warm/cold modes fail explicitly. Do not claim target
  commissioning from fake tests or UI readbacks. Existing local profile flags stay unchanged.

## Outcomes and limitations
- Hardware-free tests cover offset/gap invariance, conversions, JSON immutability,
  conflicting transition replacement, idempotent stop-segment creation, waiting-state
  guard, controller matrix/geometry preservation, initialization gates, and exactly
  one fake recorded maneuver through Running/Stopping/Waiting.
- No live mapping writes, scene download, synchronization, maneuver, recording,
  solver execution or model save was performed during implementation.
- Next: operator runs mapper preview, then UI apply while Waiting, inspects readbacks
  and native initial state/units/lateral sign, finishes genuine profile commissioning,
  and explicitly runs a single pilot. MAT export and scientific validation remain separate.


## Native mapper correction and verification — 2026-12-12
- User's first native apply exposed an incorrect source assumption: Acceleration
  offers SimpleConstant/Ramp/Table, not Constant. IMASimpleConstant exposes Constant
  but no HoldCurrentValue. Earlier UI edits were partial.
- Corrected only the braking source selection and removed that unsupported write.
  Updated the fake interface to expose the actual source names and restrict its
  properties, so the old implementation fails the regression fixture.
- All 11 hardware-free tests pass after the correction.
- With explicit user authorization, reran the UI-only instance-1 mapper while
  Waiting. It completed successfully and verified 35 scalar property readbacks,
  transition replacement and the four-segment lead chain. Evidence:
  data/S4/F1/isolated_runs/mapping/F1_0001_warm_run01.json.
- This supersedes the earlier no-native-apply limitation for mapping only. The
  project was not saved, scene not downloaded and no maneuver/recording started.
  Actual motion, units/frame agreement in native signals and acquisition remain
  separate commissioning steps; no readiness flags were automatically set.

## Recorder inventory / MAT extension
Scope: isolated runner only; preserve numerical baseline and raw attempts. Discover recorder channels, validate required subset, retain MF4, export per-channel MAT with native time and group identity, label from job split. ControlDesk MCP export verified MF4-only; use asammdf/scipy instead. Validate with small synthetic recordings, no live maneuver.
`nVerification: 14 targeted tests passed (synthetic genuine MF4/MAT + existing isolated runner fixtures). Native recorder has 120 signals; required resetApplied path is absent from active recording selection. Local profile has invalid JSON escapes in application_build_identity line 16. No acquisition, download or model changes. Export dependencies installed only in separate workspace test venv; lab Python still needs requirements-export.txt installed. Essential scientific coverage beyond reset acknowledgement remains operator-configured; no readiness declarations changed.

Terminal maneuver clock correction: accept native time zero only at Waiting after observed Running and Stopping. Preserve final zero and last pre-Waiting sample in observation metadata. Reject active-state regressions and unobserved Stopping. Shared campaign observer affected; no live acquisition performed.

User research constraint supersedes active-health proposal: no abort on overruns or extra in-run polling. Implemented passive start/end counter reads and host-only recorder cleanup after existing failure; no changes to target/task/solver/recording selection. Supplied counter resolves, cached value151 matches shutdown log. Application-state API remains unverified; no live run performed. Active stall detection and overrun abort are not enabled.

Post-capture completion fix: attempt03 reached Waiting and exporting_mat; measurement remained active because no Stop call existed. Implemented isolated completion: disable, finalize MF4, reset controller + ASM with readbacks, keep disabled, stop measurement, export MAT. Measurement stop attempted on reset failure and failed-run cleanup. Source instance duration and target application untouched. Synthetic-only validation.

User storage update: removed automatic MAT export and its dependency preflight from isolated runner. Publish finalized MF4 into configured data root/S4/F<family>/MeasurementData/<split>/<mode> with recording + attempt basename; retain original attempt evidence, protect destination collisions, checksum-copy before reset. Reset and measurement-stop sequence unchanged. No native run or old-file migration.

Terminal sampling correction: observer reads state/time separately; permit zero-time Stopping only as pending terminal reset, requiring Waiting within terminal_reset (default1s). Use existing polling; no additional COM reads. Reject active-state/nonzero regressions, restart after pending reset, and unconfirmed reset. Preserve last pre-reset time and log diagnostic sample values. Prior attempt05 manifest last stable state4/time8.002; precise failing pair was not recorded by previous code, so race diagnosis is a code-supported explanation, not a recorded pair. No native run performed.
