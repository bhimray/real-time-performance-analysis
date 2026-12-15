# S3b measurement and execution contracts

All check functions accept an evidence scalar struct and OutputFolder="" by default.
They evaluate actual measurements; they do not autonomously generate a scientific
campaign. Every check returns CheckId, Status, Reason, Measurements, Provenance and
OutputFile. Status is passed, failed, unverified or blocked. Data/tool collection
returns inspected rather than claiming a numerical pass. An incomplete positive
measurement is unverified; an observed violation is failed.

## Provenance and cohorts

Attach evidence.Provenance with Kind="recorded", InputFiles and BuildIdentity for
scientific certification. Synthetic predicate fixtures are never target evidence.
Checks 03/04/05 require Metadata (unique RecordId and Family columns, five F1-F4
records each) and Seed. Check 10 requires 25 per family. Use support.selectSamples
for local seeded sampling, not family inference from warm/cold filenames.
Metadata row order must match paired arrays; all samples and failures stay present.

## Individual evidence fields

| Check | Measurement contract |
| --- | --- |
| 01 | Trials table: RecordId, Cap, Iterations, Status, NeedsMore. NeedsMore comes from a measured longer run. Ten hard records need caps 1/3/10; retain a converged control record. |
| 02 | TimeoutMaxTime_s=0.002, Heuristic="ZERO", ElapsedTime_s, Overrun_s, Status, VariantIdentity, Usability struct with CandidateExists/FiniteOk/BoxOk/Usable. Usability need not be true. |
| 03 | Pairs struct array: Logged/Replayed complete iterate structs in the existing comparator format; LoggedCap, ReplayedCap, RecordedInitializationComplete. Missing incoming fields prevent exact replay certification. |
| 04 | Pairs: Full is cap-200 stored iterate cell vector; Short is a cell with cap-3 and cap-10 stored iterate vectors. Include iteration zero. Early convergence leaves unavailable comparison coverage unverified. |
| 05 | First/Second label tables with RecordId, start, ref_status; two rows per cohort record, one warm and one cold. Compare actual independently generated label values/statuses, not matching exceptions. |
| 06 | Traces is the nine failure-result structs, including CaseId/Status. Missing, synthetic or blocked traces do not certify behavior. |
| 07 | PhysicalY, PhysicalReference, PhysicalW, MeasuredCost, CostScaling vector, N=1, CondensingN=1, TerminalWeight=0, Slack=0, VariantIdentity, UnitsEvidence. Physical W/y must be independently computed, not copied from get_cost. |
| 08 | PlusCost/MinusCost/Steps/LowerMultipliers/UpperMultipliers are record-by-state matrices; StateScale is a row vector; ActiveSetsEqual marks both perturbations matching the base active set for every state. Ten eligible records; h=1e-3*StateScale, relative costate error <1e-3. Perturbed costs come from actual pinned refinements, not a surrogate. |
| 09 | Statistics is a cell vector of raw [iteration,r_stat,r_eq,r_ineq,r_comp,...] tables. Tolerances has four positive values; Statuses and Iterations identify each solve. Twenty development records. No residual-history interpolation; diagnostic scales stay one. |
| 10 | Outcomes table: RecordId, Start, Variant, ReferenceStatus, ObstacleActive. Include both starts for MIRROR and PROJECT, all 100 cohort records. unresolved outcomes stay in every denominator. Rates are descriptive; below-80% warm resolution triggers ordered fallback work, not automatic per-record switching. |
| 11 | Runs struct array: Vx, Theta, Vy, ReferenceSpeed, SpeedError, AfterLowSpeedRule vectors for every pilot run. Theta is the physical heading used by A3, not an unadjusted heading-error signal. Compare c against its initial value; no post-low-speed samples. |
| 12a | Residuals cells are raw [iteration, four residuals,...] reference-refinement histories; OnlineStatus and ObstacleActive identify eligibility. Ten online-converged inactive-obstacle records. |
| 12b | Same Residuals layout plus ObstacleActive. Ten active-obstacle records; report iterations and mean successive finite residual ratio with no performance threshold. |
| 13 | OnlineIterations, NoRegIterations, OnlineInputs/NoRegInputs (record-by-3 physical inputs), OnlineStatus, NoRegStatus and VariantIdentity. At least twenty identical frozen pilot problems; preserve each variant failure. |

## Offline tools and missing native dependencies

onlineReplay and references accept Records, Config and dedicated matching solvers;
both starts are default. Supply Preparation from verified preparation and enable
AllowSolverExecution only when an actual experiment is authorized. references
accepts cached Online cells with rows=records, columns=Starts; it does not rerun
those online solves. refinement accepts the existing z.Record/z.Config/z.Iterate.
capStudy collects all independent caps once; solveAtCap uses existing replay_setup,
solve_record and capture_iterate and reuses online_run at cap 200. A failed run is
retained with its error; it is not silently omitted from the cohort.

labels accepts Warm/Cold saved-reference pairs and calls existing make_labels.
The caller attaches dataset identity keys before the exact A8 writer. descriptors
joins explicitly measured scene/launch/history tables by family/instance/k and
uses the supplied DS0/DS1/DS2/ObstacleCountColumn contract. It does not guess the
sixth state, historical usable-solve activity, timing offsets or obstacle speeds.
Missing columns block export. A raw recording filename alone cannot supply all A16
fields. Preserve accepted five-state differences and report unavailable quantities.

testVariant specifies timeout, cost and no_regularize settings. buildTestVariant
reuses the existing dedicated create_solver factory by default when AllowBuild=true
and the matching archived Config is supplied. Test profiles use separate build names
and include their option overrides in the fingerprint. The cost profile has N=1,
cond_N=1 and zero terminal weights; it does not alter stage weights/cost_scaling to
force a pass. Ordinary online/reference profiles retain their existing settings.
An explicit factory(spec) callback remains available for other verified toolchains.
AcadosOcpOptions was initially unresolved on the MATLAB path; its configured installed
v0.5.4 source was then inspected read-only and the exact option fields verified.
No native build or solve was run during implementation. Build compatibility still
requires the existing environment/commit/compiler checks and actual experiment evidence.
measureCost requires the verified N=1 variant metadata and explicit mutation
permission; it uses reset/set/get_cost and never solve.

## Failure hook driver

Each failureNN defines the actual injected status/jobs/plan defect and expected
behavior. Supply driver(scenario, injectCandidate), targeting the real wrapper.
Before wrapper usability evaluation, call the injected function for that job.
Honor candidate.Called=false by skipping the solver for case 06. Return:

- Kind="target_wrapper_trace" for measured wrapper traces ("synthetic" in tests).
- PolicyIdentity identifying the actual version/backend. Do not substitute the
  existing age-expiry ASM adapter for A6 or change its policy to pass a test.
- Trace table: Job, RawStatus, Called, CandidateExists, FiniteOk, BoxOk, Usable,
  AppliedInput (one row-by-3 matrix), InputSource, PostFailure.
- For case 03, also Overrun_s. For case 08, WarmStartBaseJob and ShiftStages.

Trace Job=k is the launch sample; AppliedInput is the command at that sample.
Thus a failed job(k) affects the command at k+1. Case 08 must show hold at 41-43,
job43 initialized from job39 shifted four stages, and normal application at 44.
Trace labels/acceptance are outputs of the actual wrapper, not injected pass flags.
The hook modifies raw candidate status/plan only. Case 06 must identify not_created
in the wrapper's own trace. Current DEV-09 policy differences remain reportable
failures or integration blockers, not automatic controller changes.

## Reporting

instrumentCertificate combines 12a/12b into row 12, yielding thirteen rows even
with missing evidence. It downgrades positive synthetic/missing-provenance results
to unverified. campaignSummary records explicit A10 content but never declares a
freeze. writeTables validates exact A8 order and writes labels.csv, descriptors.csv
and descriptor_columns.json only when explicitly given a central output folder.
JSON/text artifacts are recording/campaign named, with no generated version IDs.

## Optional native-study storage

Full iterate/reference histories use recording-named MAT v7.3 files plus a small
JSON manifest when OutputFolder is explicitly supplied. This avoids expanding
large numerical arrays into JSON or the prompt. Checks retain compact objective
JSON; the separate A8 writer produces CSVs. With OutputFolder="" no files are saved.
These export implementations were not exercised during development: no recording
MAT results, CSVs, plots or native solver outputs were generated.

## Superseding readable preparation and time-selection contract, 2026-12-07

The current prepareRecording(input) returns a complete readable record. Defaults
are RunningState=3, StoppingState=4, ControllerPeriod_s=0.05 and ControllerDevice=
Platform_3. prepareRecordings saves each recording to its recording-
named preparation folder. A missing following Stopping segment aborts preflight;
unreadable files are reported explicitly. No clock-evidence string is required.

record.preparation.Status is prepared; Boundaries includes both 3 and the whole
following 4 segment, and Task2Boundaries identifies actual recorded observations.
StoppingEnd_s is the last recorded state-4 sample; an unobserved exit is flagged.
There is no fixed 12-second endpoint. Existing numerical importer validation remains
separate, and incomplete decoded horizons are not silently fabricated.

selectTimeRange(record,TimeMode="maneuver") selects the complete 3+4 interval;
task2 selects first/last recorded Task 2 points in that interval; custom accepts
inclusive native bounds; all returns the full record unchanged. Original samples
remain saved. Native time is preserved; source row maps and relative coordinates
are attached only to selected in-memory views. Use the full record for a new selection.
[Usage, variables and Stopping-only examples](../../../data/S4/F1/analysis/PREPARED_DATA_GUIDE.md)
are the current preparation reference. This section supersedes earlier clock-gate
or inspection-only descriptions in historical documentation.
