# Family 1 S4 recording contract

## Manifest: data/S4/F1/dataset/recordings.csv
One row per complete acquired trajectory. Required columns:

| Column | Meaning |
| --- | --- |
| Instance | Numeric scenario ID; first batch 1Ã¢â‚¬â€œ20 or 151Ã¢â‚¬â€œ160 |
| Split | training or calibration; determined by the verified instance definition |
| Recording | Unique source recording name, preserving warm/cold recording identity |
| ReadableFile | Existing full readable MAT, variable record; raw input remains untouched |
| ConfigFile | Exact captured configuration/build MAT or manifest accepted by loadStudyConfig |
| InstanceFile | MAT containing the exact generated instance, not a new redraw |
| FrozenEvidenceFile | Full-history actual solver input/output/iterate evidence, below |
| SampleMapFile | CSV with k and RecordIndex; bind to native task counters/job IDs |
| DescriptorFile | Verified feature supplement MAT; no fabricated default values |
| RunEvidenceFile | Measured closed-loop outcomes and full history trace |
| BuildIdentity | Actual recording build identity; current source revision is not a substitute |

Write file columns relative to the source checkout using forward slashes. Existing absolute paths are accepted for older manifests. Preserve acquisition build identity as provenance. See [portable path rules](HOWTO_regenerate_v1.md#portable-paths). Preserve
native millisecond/sub-millisecond timestamps. A missing acquisition sample is not
an early-finished run; record each case honestly rather than renumbering rows.

## Frozen evidence MAT
Variables: `frozenEvidence` struct array, `provenance` struct.
Provenance: Recording, BuildIdentity, source channel names, dimensions, and original
native clock/job association. Each element has Index and Time_s matching the importer.
Extra canonical fields must agree with existing imported values, never replace them.

Capture full incoming InitialIterate (x,u,z,pi,lam,sl,su) and true returned arrays.
For the replay-convention check also provide `LoggedIterates`: genuine online
iterates 0:L. A regenerated PC history must not be relabelled as logged target history.
Provide logical `LoggedObstacleActive` from the actual logged returned solution,
with activity source/margins/slacks retained in provenance. Do not substitute a
warm-start guess, proximity test or cold-reference activity for this field.

If target instrumentation cannot expose intermediate iterates, report that coverage
limitation; the PC zero-lambda experiment can be studied separately but cannot prove
agreement with unrecorded target iterates.

## Descriptor supplement MAT
Variables: supplement table and provenance struct. `supplement.RecordIndex` is
unique and covers the selected samples. `provenance.Recording` names its source.
The existing descriptor builders supply scene/launch/history features first; the
supplement supplies verified additional features by exact original RecordIndex.
Supply provenance per replaced column, physical units, stage/job identity and method.

Important expected columns: lead_speed_mps, lead_acceleration_mps2, target_speed_mps,
prediction_error_norm and, where needed, actual returned activity counts/changes.
Prediction error is the scaled measured current state minus that same sample's
prediction from its identified usable plan; store base job and prediction age.
Never use a future measurement or the previous selected sample as a history substitute.
Use activity_source="recorded_returned_solution" only after verifying true returned
X/U/slacks and job association. The first unavailable history stays unavailable.

## Run evidence MAT
`outcome`: one-row table with Recording, Completed, Collision, Stopped, RunOff,
SoftwareFailure, EventTime_s, PostFailureFraction, ObservedDuration_s, Jcl.
Retain separate event times in additional named columns. Jcl is A9.11 physical cost
over observed plant samples, including prescribed soft-row penalties. Do not rank
short failed runs as better and do not fabricate a failure penalty.

`trace`: full-run table with Time_s, Iterations and ActivityState (plus raw channels
and native counter/job associations). These are full history data, not sparse labels.

## Timing and platform
Record actual machine/session fingerprint for time_tot, SQP iterations and c_ref.
A9.12 requires up to 500 distinct F1 development samples, cap 10, same machine/session;
report shortages/exclusions. Never normalize target time using a desktop reference.
Gate A separately uses the fixed-effort timing variant, cap 5 and target turnaround.

## Completion checks
Preserve all label statuses, no-hit reasons, branches, external-reference flags and
missing channels. A valid dataset row is not equivalent to a converged solver.
The retained five-state/N40 physical-input baseline remains documented; it is not
silently converted into the six-state assignment model by collecting these fields.


## Export identity and supplementary channels
The authoritative dataset MAT/CSV retains recording keys. labels_row_identity.csv
maps each fixed-schema A8 export row to its recording; repeated instance IDs are
never evidence of one shared trajectory. Supplement provenance must contain Fields:
a struct naming each supplemented column's native channel or verified calculation.
The code does not guess telemetry channel names for recordings not yet collected.

For normalized timing supply native_timing.mat with measurements table (Time_s,
Iterations plus recording/sample/start identities) and an actual fingerprint struct.
The fingerprint must match timing_reference.mat exactly, including measurement
session and machine. Configure TimingEvidenceFile when assembling the final dataset.

S4 processing Figure 2 uses current_noninactive_count from the current actual
logged solution (all relevant row groups), not the previous solve's obstacle count.
Supply it with per-column provenance in the supplement. Full trace ActivityState
may be a row-state matrix; any row-state change is marked in Figure 4.

H-T compares all four predictors on a common complete DS2 cohort, reporting excluded
training/calibration rows. Rows with unverified activity are excluded from that
comparison. H-F compares all three predictors on a common complete DS1 cohort and
reports excluded feature rows. Missing columns are an error; missing row values are
not imputed. Thus the first launch with no history need not invalidate all later rows.

## Verified direct-readable evidence mode (2026-12-14)

A manifest explicitly declaring EvidenceMode=readable_direct can use the full,
verified direct S-function channels in ReadableFile instead of duplicated frozen
MAT/sample-map files. The preparer requires the direct decoder, exact source-sample
verification and complete recorded incoming initialization. It builds k from actual
resultJobTick, requiring resultValid, the same run and matching launch job identity
inside Running. Numeric metadata clocks are used without a duration round trip,
rounding, interpolation or invented rows. Missing k remain explicit coverage gaps.

InstanceFile may reference the existing artifact/Cohort/Instances library. The
requested acquisition definition is checked against that library. Failed source
preparation remains an explicit SourcePreparationStatus/Reason row; the preparer
returns an Issue rather than silently deleting that trajectory. Supplementary
LoggedIterates, verified activity/feature supplements and measured run outcomes
remain necessary for the downstream objectives that require them; this mode does
not fabricate these quantities. ConfigMatchConfirmed records the owner's declared
configuration equivalence; captured SDF paths remain declared application identity,
not newly verified binary fingerprints.
