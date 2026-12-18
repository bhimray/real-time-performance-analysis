# Gate A measurement and identity contract

Status: specification frozen on 2026-12-17; implementation and native path bindings remain pending. This is a contract, not acquisition evidence. Machine-readable inventory: `gate_signal_contract.json`.

## Identities

- Immutable record key: library SHA256 + record_id (1..10). The lookup contains original Recording/k, instance/split and logged obstacle stratum.
- Unique measured-trial key: session_id + condition_id + solve_id. A solve_id is allocated once per attempted solve and never silently reused on retry. Store repetition_id (1..20), requested_record_id and returned result_solve_id alongside it.
- condition_id=0 is a separately built no-load-model application; condition_id=1 contains the load model. load_level_pct identifies one of nine calibrated levels within condition 1. Never pool no-load-model with the with-load 0% condition.
- The solver run_id port will carry solve_id, not record_id, once repetitions are implemented. Existing target output record_id currently forwards resultRunId; rename/remap it when implementing this distinction. Do not retain that misleading meaning.
- session_id is host-assigned and also stored in the manifest; measured solve IDs and condition/repetition metadata must be captured in MF4 so separate streams can be joined without row-number guessing.

## Replay phases

Freeze the new state codes as 0 idle, 1 reset, 2 solve, 3 await/validate, 4 complete, 5 fault. Current driver uses different internal codes and has no exposed phase; migrate only the target driver and document the change. Keep warmup_active separate from phase. A fault latches failure_reason: 0 none, 1 reset timeout, 2 result missing, 3 returned ID mismatch, 4 iteration count mismatch, 5 load failure, 6 abort, 7 configuration error. Never label an unknown cause with a specific code.

Arm only after recording is active. Snapshot condition/session/schedule controls at arming; reject changes while busy. Hold each requested identity and frozen problem stable until its result is recorded. Advance only after completed-result validation. Done means scheduled attempts finished; completed_solve_count alone cannot hide failed/excluded trials.

## Required signals

Use the JSON inventory as the exact channel checklist. Present replay outputs: command_u0 (3), solver_status, solver_time_s, qp_time_s, linearization_time_s, sqp_iterations, solver_reset_ack, result_valid, record_id, job_tick, done and driver_fault. Other replay controls/identity, load outputs and native RTOS variables listed there remain work items.

Capture controller outputs and task turnaround/call/overrun counters at their native controller task rate. Capture load requested/applied K, load errors and load RTOS timing/counters at the native 1 ms rate. No display-refresh sampling or timestamp resampling. Profile declarations do not substitute for recorder membership and observed samples.

For the no-load-model arm, load-model/load-task signals are genuinely absent. Declare them not applicable in that arm's manifest instead of logging fabricated zeros. Preserve the same controller capture set and settings across application arms. Record differences in communication/capture overhead.

A14 also requires the full returned x/u/pi/slack solver outputs to remain available for validation. They need not be streamed in every timed run. Full SQP trajectories are outside this timing channel set. Verify this separation and solver-side history overhead before freezing the timing build.

## Timing association and result checks

A result row requires result_valid=1 and returned result_solve_id matching the armed trial. Require actual sqp_iterations=commanded_cap=5 for retained timing observations; retain/count other attempts with exclusion reasons. Status/finite-command checks alone are not full-plan usability certification.

Task turnaround can represent a different invocation than the concurrently sampled result. Establish the relationship with counters and a controlled test, then store the explicit association rule/version. Do not substitute solver_time_s for task turnaround or shift signals until they look aligned. Preserve raw timestamps and counter resets/gaps; report unknown associations as invalid timing evidence.

Stop or faulted applications preserve partial MF4 evidence and end host measurement. No acquisition health thread or repeated target reads are added to the timed task.

## Session manifest (saved outside timed execution)

Store actual application/build hash, solver source/options/toolchain hashes, library hash/record map, full seeded schedule/order, requested/achieved load calibration table and version, core assignments (controller/load/host), processor/clock/LLC, OpenMP/thread settings, startup period scaling=0, session date/day, warm-up 200-solve episode and reset boundaries, recorder inventory/native bindings, timestamp and turnaround resolution, capture overhead, expected/observed trial counts, exclusions/retries and MF4 checksums. Keep the convention check explicitly on hold.

## Binding and acceptance

1. Implement missing model outputs and fixed identities before selecting recorder channels.
2. After the target build, discover the actual native ControlDesk paths. Fill controldesk_path and path_verified only from observed variables; no paths are guessed in this contract.
3. Validate expected channels against the enabled recorder inventory for the selected arm.
4. Record one armed trial and prove correct reset, IDs, cap and result; establish timing alignment and resolution. Check samples/validity and finalization offline.
5. Freeze the inventory/version for calibration, dry run and study. Changes require compatibility review or a new acquisition series.

Next task: implement the target driver controls/identifiers and minimize/freeze timing instrumentation; then build the separate load model. No target model was changed when defining this contract.
