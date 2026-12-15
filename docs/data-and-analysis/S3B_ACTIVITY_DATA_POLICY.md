# S3b descriptor activity data policy

## Current decision

The user approved replacing the temporary guess proxy with returned-solution
activity. New descriptor runs default to `ActivitySource="returned"` in S3b and
the shared S4 analysis path. Existing saved descriptors/results are not rewritten.
This supersedes the earlier approval gate for this specific, now-authorized change.

Use `RecordedX`, `RecordedU`, `RecordedLowerSlack` and `RecordedUpperSlack`
from the same solve. Reuse `reference_metadata` for the existing physical-unit
margin/slack classifications, row scales and stage layout. Preserve DEV-03/04
and the other numerical baseline differences; solver settings are unchanged.

## Verification and history

`verifyReturnedActivity` requires the readable horizon's verified direct S-function
source, complete finite X/U (including X0/U0) and returned slacks. Native output
time must uniquely equal the frozen record time; result validity must be one and
the returned result job tick must equal that earlier solve's launch job tick.
Arrays must exactly match the corresponding direct horizon slice. No timestamp
rounding, interpolation, unshifting, reconstructed node zero or guess substitution.

`historyDescriptorTable` still finds the previous usable solve using recorded
usability/result job IDs from the full recording within the maneuver boundary.
Activity changes compare its returned activity with the immediately preceding
recorded solve only when launch ticks are consecutive. Missing preceding outputs
leave changes unavailable; current/future outputs are never substituted.
Returned multipliers are not required for these existing margin/slack activity
counts. Unknown multiplier entries stay unknown; no duals are fabricated.

## Options and provenance

```matlab
activitySource = "returned"; % Default for direct solver-output recordings.
% activitySource = "initial_guess"; % Explicit legacy proxy for older recordings.
result = ecu.s3b.offline_tools.runDescriptorsBatch(recordingFolder, ...
    ActivitySource=activitySource, ...
    OutputFolder=outputFolder);
```

Both `run_descriptors.m` and `run_s4_descriptors.m` expose this variable at the top.
The S4 dataset preparation builder explicitly requests returned activity.
Missing/unverified returned data leave affected activity fields NaN and record a
reason; there is no silent proxy fallback. Other available history features remain.

Saved provenance retains `activity_source`, `activity_slack_source`,
`activity_job_tick`, `activity_recorded_shift_steps`,
`returned_activity_data_available`, and previous-usable record index/time.
Returned mode writes `recorded_returned_solution`; explicit proxy mode writes
`recorded_initial_guess`. Shift steps remain contextual metadata, never an
operation applied to returned trajectories. Provenance is not a predictor.

## Explicit legacy proxy

`initial_guess` uses the earlier job's own WarmX/WarmU and before-solve
InitialIterate.sl/su. Names are historical: cold guesses may be canonical, while
warm guesses may contain shifted plans. Preserve inputs exactly, including node
zero; do not mix returned slacks with guesses or claim exact returned activity.
Returned-data availability alone does not override the chosen source mode.

## Existing artifacts and regeneration

Saved tables retain their original source until separately regenerated. To adopt
the new method later, regenerate descriptors from compatible direct-output readable
recordings/selections, then any exported tables or downstream fitted artifacts
that depend on those changed columns. Replays, references and labels do not need
rerunning solely for this descriptor-source change. Recording-based overwrite
rules apply only to a separately requested generation run; raw data stay protected.

Six small synthetic tests cover returned arrays/slacks, explicit proxy mode,
missing/stale/invalid output rejection and past-only activity changes. No solver,
real descriptor batch or scientific result generation was run for this change.

## Direct recording channel integration

The direct layout now binds planUsable/previousJobTick under result_handling and
jobTick/runId under run_control, retaining explicit custom and legacy bindings.
History additionally verifies same-run result-valid/job correspondence before
using returned activity. Final residuals use decoded direct Out7. Consecutive-job
requirements preserve unknown activity changes across observed gaps. No prior
genuine solve uses the A16 zero-change convention. The separately approved
temporary prediction-error convention is described below.

Measured traffic speeds and commanded acceleration metadata are separate scene
inputs, with provenance outside predictor columns. See
[the direct descriptor guide](../../scripts/s4/analysis/offline_tools/README.md#direct-recording-descriptor-bindings).
Saved historical proxy or incomplete descriptors are not rewritten automatically.

## Temporary job-based prediction error

The user approved using recorded job ticks and warm-start shifts for now, despite
RTOS overruns. This affects only direct-output prediction-error descriptors; it
does not change returned activity, the online controller or warm-start operation.

`jobPredictionErrors` reuses the matched previous usable returned plan in the same
run and maneuver. Compute age = currentJobTick - baseJobTick and stage = age - 1.
The offset follows the one-step-ahead launch convention: returned stage zero
predicts the sample after the base job. Compare that stage with the exact native
`ASM_adapter/measurement.x[0:4]` at the selected controller row. Do not use xLaunch,
the overwritten first guess state, reconstructed guesses, or future outputs.

Both warm-start jobTick and jobTickPrev must match the selected current/base jobs;
recorded shiftSteps must equal age. Missing/ambiguous or incompatible-clock signals,
run changes, invalid bases, nonpositive/noninteger ages, mismatched shifts,
out-of-horizon stages or nonfinite states leave the norm NaN with a reason.

The existing predictor is norm(measuredState - predictedState,2), without new
scaling. It mixes physical state units and is not the K0/D_U-scaled e_pred metric.
Separate provenance stores the error vector, base/current ticks, age in jobs,
shift, zero-based stage, measurement timestamp, method and unavailable reason.
Only prediction_error_norm enters the existing DS2 predictor list.

Method: `recorded_returned_job_age_temporary`. It is not verified physical-time
alignment. In the inspected warm recording, RTOS overrun counts increased while
job ticks advanced by one and shiftSteps stayed one. RTOS turnaround also appeared
one recording row after its corresponding solver duration. Do not infer missed
physical periods from job age, round timestamps, or automatically change stages
using acquisition-time differences.

When reliable measurement-capture/plan-base timing is established, report the
evidence and ask the user before replacing this temporary convention. Existing
artifacts retain their original values until the user regenerates descriptors and
dependent datasets/tables. References, labels and solver studies need no rerun
solely for this extraction change.
