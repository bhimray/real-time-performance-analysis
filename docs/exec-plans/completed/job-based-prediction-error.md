# Temporary job-based prediction error

## Purpose and scope

Implement the user's approved job-tick/shift-based descriptor now, retaining the
known overrun limitation. Preserve current-five-state-N40-physical-input-v1,
Ts=0.05 s and existing DEV-03/04 controller/model choices. No solver settings,
warm-start logic, activity calculations, labels or reference calculations change.
A6 supplies the one-step-ahead stage convention; A9.10 supplies measured minus
predicted state and base/age provenance. This does not claim exact physical-time
A9.10 alignment or implement its separately scaled e_pred metric.

## Progress

1. Read instructions, baseline and A9.10; verified the live MATLAB MCP session.
2. Reused full-history same-run usable-base matching in historyDescriptorTable.
3. Added jobPredictionErrors, native measured-state extraction, warm tick/shift
   checks, error vector/norm and provenance. Legacy recorded norm behavior remains.
4. Ran seven new synthetic tests and seven affected returned-activity tests.
   A floating-point test assertion was corrected to machine precision; only that
   test was repeated after the correction. All fourteen distinct tests passed.
5. Verified samples 183/184 in memory and ran Code Analyzer on three MATLAB files.
6. Updated the extraction guide and data policy. Saved results remain untouched.

## Discoveries

For F1_0001_warm_run01_training_attempt08, measured x is available under ASM_adapter
on the same native controller clock. readable.states instead exposes solver lbx_0,
the predicted launch state. Warm-start stage zero is overwritten by that launch
state and must not serve as the previous prediction.

Around rows 182-185, RTOS Overrun Count is 578,585,589,594 while warm jobTick is
49,50,51,52 and shiftSteps is always 1. Task turnaround closely matches the prior
row's solver duration. Exact physical plan/measurement time matching remains open.

## Decisions

For the previous usable base, age=currentTick-baseTick; select zero-based
stage=age-1. Require positive integer age, matching warm-start jobTick/jobTickPrev,
shiftSteps=age, same run, earlier valid returned base, exact native clocks, finite
measured/returned states and available stage. Keep failures unknown with reasons.
No guesses, resampling, timestamp rounding, stage extrapolation or RTOS-based
automatic correction. Store method recorded_returned_job_age_temporary and the
error vector/base/current/age/shift/stage/measurement timestamp outside predictors.
Ask the user before replacing this with future physical-time alignment.

## Outcomes

Fourteen targeted tests passed; three edited/new MATLAB files had zero Code
Analyzer issues. Integrated history extraction on warm row 183 selected base job49,
current job50, age1, stage0, norm0.237241589810. Row184 selected base50/current51,
age1, stage0, norm0.639252244855. Neither result is certified physical-time aligned.
No solver, batch study, saved descriptors or assembled dataset was generated.

Next user actions: run_s4_descriptors, then run_s4_assemble_dataset; regenerate
dependent exported/fitted artifacts as needed. References/labels need no rerun
solely for this change. Invalid source evidence can still leave DS2 incomplete.

## Recovery and validation commands

The coordination workspace job_prediction_error_fix/manifest.json records original
hashes and before/ retains scoped originals when published. Restore only these
scoped files to undo. Do not reset the working tree or overwrite raw/results data.
New test: tests/s4/testJobPredictionErrors.m; affected test:
tests/testReturnedDescriptorActivity.m. Run through MATLAB runtests with explicit
file paths. Read-only integration uses historyDescriptorTable with the existing
readable recording, config, full imported history and selected rows183/184.
