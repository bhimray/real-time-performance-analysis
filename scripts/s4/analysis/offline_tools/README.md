# Offline Tools

## Direct-recording descriptor bindings

The default legacy signal map is retained. For a readable file verified as
`direct_sfunction`, the unmodified default map resolves to these native identities:

| Descriptor input | Original channel | Block suffix |
| --- | --- | --- |
| Usability | planUsable | /result_handling |
| Previous result job | previousJobTick | /result_handling |
| Launch job | jobTick | /run_control |
| Run ID | runId | /run_control |
| Cap | solverInputs.iter_cap | /assemble_problem |
| Final residuals | solverOutputs.kkt_residuals | decoded direct Out7 |

Explicit custom maps are preserved. Direct history requires exact native times and
matching result-valid, returned job and run identities. Previous usable jobs come
from full same-run history; no current/future result supplies a launch feature.
Activity changes require consecutive job evidence; missing/skipped jobs remain
unknown. With no earlier genuine solve, the A16 activity-change convention is zero.

### Measured speeds

`measuredTrafficSpeeds` reads `record.traffic.Speed_mps`, already decoded from the
raw Fellow speeds (km/h divided by 3.6). The verified lab ASM horizon uses two active
slots in ascending order. For direct recordings, match those actors against frozen
obstacle parameters after advancing measured station by speed*Ts. Check lateral
position and the next horizon increment too. No closest-actor guessing, timestamp
rounding or metadata-speed substitution is used. Legacy geometry matching remains
available for older recording layouts. All scene predictor columns remain numeric
and unchanged; source/slot/offset details are saved separately as SceneProvenance.

### Commanded lead acceleration

`run_s4_descriptors` exposes sceneMetadataFile, defaulting to
`data/S4/F1/dataset/instances/recording_scene_metadata.json`. Each matching acquisition
entry is rechecked against its requested instance, run manifest and applied ModelDesk
readbacks. Full/other cohorts without a matching entry retain unknown acceleration.

Acquisition elapsed time can drift from ASM progression under overruns. For the
verified constant-braking-to-stop profile, the phase is qualified using recorded
lead speed: strictly between the verified initial speed and zero indicates the
braking interior; stopped speed gives zero commanded acceleration. Before braking,
verified initial speed gives zero. Ambiguous initial-speed/onset boundaries, invalid
metadata or missing measurements remain NaN. No velocity derivative is estimated.
This is commanded scenario acceleration with recorded phase evidence, not measured
plant acceleration. The metadata's nominal phase times remain provenance.

### Validation and regeneration

Fourteen targeted tests passed, including legacy/custom-map preservation, actor
matching, phase boundaries, metadata readbacks, returned activity, skipped jobs and
run boundaries. Thirteen changed MATLAB files passed Code Analyzer without issues.
Read-only checks on five selected launches each from one warm and one cold recording
matched all previous usable jobs and returned activities; scene features were
complete for all ten. No saved descriptors/results were regenerated.

Those earlier checks left prediction_error_norm unavailable. The user subsequently
approved a temporary job-based calculation for direct recordings:

```matlab
age = currentJobTick - previousUsableJobTick;
stage = age - 1; % Zero-based returned state stage; base job launches one step ahead.
predictedState = previousRecord.RecordedX(:, stage + 1);
predictionError = measuredState - predictedState;
predictionErrorNorm = norm(predictionError, 2);
```

Measured state comes from ASM_adapter/measurement.x[0:4] at the selected native
controller timestamp. Warm-start jobTick/jobTickPrev and shiftSteps must agree
with the matched usable base and age. Missing or inconsistent evidence remains
NaN. No new scaling, timestamp rounding or interpolation is applied. This raw
state norm is not the separately scaled e_pred metric.

History provenance includes prediction_error_vector, prediction_base_job_tick,
prediction_current_job_tick, prediction_age_jobs, prediction_shift_steps,
prediction_stage, prediction_measurement_time_s, prediction_error_source and
prediction_error_reason. These are not extra predictor columns. The method is
recorded_returned_job_age_temporary: job age can differ from elapsed physical time
during RTOS overruns. Future physical-time alignment requires user approval; see
[the data policy](../../../../docs/data-and-analysis/S3B_ACTIVITY_DATA_POLICY.md#temporary-job-based-prediction-error).

Seven new synthetic tests and seven affected returned-activity tests passed.
Read-only integration checks of warm samples 183/184 produced 0.237241589810 and
0.639252244855, with age 1 and stage 0. Three MATLAB files passed Code Analyzer.
No solver or saved descriptor generation was run.

When ready, the user can run `run_s4_descriptors`, then `run_s4_assemble_dataset`.
Existing saved descriptors and assembled/exported outputs retain old values until
explicitly regenerated. Labels, references and solver studies need no rerun solely
for these extraction changes. H-T/H-F calibration/fold requirements still apply.
