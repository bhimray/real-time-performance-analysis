# S3b recorded descriptor wiring

## Scope and plan
Preserve the current five-state baseline (DEV-01/02/03/04/08/10/11), equations,
geometry, initialization and solver settings. Reuse A16 scene/launch/history
semantics and existing import/geometry/activity/table helpers.
1. Inspect explicit source metadata, then wire selected launch data.
2. Match recorded previous-job usability against FULL recording job history.
3. Preserve absent fields as NaN with availability/reasons; never use future solves.
4. Keep progress and save descriptors only when the user runs the script.
5. Run small synthetic validation and syntax checks; no real analysis/build/solve.

## Progress
Code applied. Eight changed MATLAB files passed syntax checks with zero errors.
Small synthetic checks passed for launch extraction, bound-derived friction,
past-only sampling, unselected previous usable job selection, future-event
exclusion, missing returned output/usable handling, and keyed table assembly.

## Discoveries and decisions
Recorded channels include command_hold planUsable, launch jobTick, warm-start
jobTickPrev and iter_cap. An explicit source map defines their existing delayed
previous-result semantics. Incompatible clocks/job IDs leave history unavailable.
No nearest/future matching or status-based usability is inferred. Station is a
separate recorded parameter, not an invented sixth model state. Traffic roles
require exact geometric identity. Missing accelerations, returned plan activity
and prediction-error telemetry remain unavailable. No extra cohort label is added.

## Outcomes
Scoped code checks complete. Actual descriptor generation belongs to the user.
No solver, reference/online calculation, real descriptor batch or scientific
export was executed. Recording access was limited to source channel metadata.
Optional accelerations/speeds/prediction-error fields remain unavailable unless
verified native signals or exact traffic identity supply them.
Recovery uses the scoped pre-edit backup and preserves all recordings/results.
