# S4 direct solver recording adapter ? 2026-12-14

## Purpose and boundaries
Make the existing full-readable preparation entry point work with all 60 Family 1
MeasurementData exports. Preserve five-state/N40/physical-input baseline, S3b
calculations, native clocks and all raw samples. No controller/solver/cache changes,
vehicle simulations, solver calls or batch data production are authorized by this
maintenance task. The project owner will run preparation.

## Ordered changes
1. Keep recursive MeasurementData discovery and acquisition-manifest compatibility.
2. Accept the verified run_control/jobTick path while retaining launch_tick_function.
3. Decode the verified S-function Out1?Out26 order with strict labelled element and
   native-clock checks. Keep incoming initialization separate from returned X/U.
4. Preserve returned X0/U0 when importing direct outputs; legacy missing-node behavior
   stays on its legacy path. Keep returned multipliers and diagnostic buffers.
5. Expose history length/result identity, retain reset/stale samples without claiming
   usability, and preserve the observed/incomplete stopping boundary flags.
6. Validate only affected helpers and representative warm/cold inputs in memory.
7. Publish code and update usage/validation notes. Do not run the 60-file batch.

## Progress
- Read the current helper contracts, retained baseline and the verified lab port map.
- Added readRecordedArray and decodeDirectSolver; routed only the verified direct
  Out26 layout to the new decoder. Existing legacy decoding remains separate.
- Added run_control launch-tick support and preserved the existing warm tick paths.
- Five in-memory contract tests passed: index ordering, missing array rejection,
  mixed-clock rejection, legacy ticks and new ticks. No fixture MAT files were made.
- Real F1 training warm/cold representative preparations passed in memory: each has
  11,545 channels, with 266/187 native solver samples. Existing exact round-trip
  checks verified every original channel/time. Incoming initialization was complete;
  a schema-only canonical import preserved direct returned X0/U0.
- Both representative captures ended in Stopping; StoppingExitObserved=false remains
  retained. No completed tail or measured outcome was fabricated.
- Added per-record batch progress, a CSV preparation summary and updated README.

## Discoveries
Lab reference origin/scalexio_model_lab at 4bc427b8 maps Out2 to utraj (120), Out3 to
xtraj (205), Out13 to QP history (201), Out14 to residual history (4 by 201), Out15 to
history length, Out17?22 to incoming/returned initialization snapshots, and Out23?26
to reset/result validity/run/job identity. The project owner verified the mapping.
Out14 is recorded with two indices; vector assumptions would lose its ordering.

## Decisions
Use separate direct and legacy dispatch paths. No changes to optimization equations,
status mapping, hold policy, dimensions, scaling or solver settings. Applicable
DEV-01/02/03/08/09/10/11 remain retained; decoding recorded ports does not close them.
The full raw source remains authoritative; no rounding, resampling, filling missing
samples, or replacement of returned trajectories with warm-start guesses.

## Outcomes and next step
Code/representative validation complete; publish the scoped files. The owner can run
startup_project followed by run_prepare_acquisitions, then inspect preparationSummary
and dataset/readable/readable_preparation_summary.csv. Status readable_prepared is
not an S4 conformance certificate. Unconverted inputs, matching build/configuration
identity, full S4 manifest, offline studies and dataset assembly remain subsequent
work. Repeating preparation overwrites only its own recording-derived outputs.

## Recovery
Failures are recorded per input; raw inputs remain untouched. Inspect Status/Reason
before continuing. No solver retries or broad regression runs are needed. Rerun only
affected validation after a demonstrated mapping change. Backups of files replaced
by this task are retained in the coordination staging directory.
