# S3b: individual objectives for warm and cold analysis

[Saved execution plan](../../docs/exec-plans/active/s3b-recorded-data-preparation-2026-12-07.md)
and [measurement contracts](CONTRACTS.md). Follow requirements and accepted
baseline/deviations together; this implementation does not migrate the controller.

## Entry points

Run startup_project once. Every script defines variables/options then makes one
objective call. Replace its empty input variables with actual prepared data or
saved evidence. Empty evidence reports blocked; it does not invent measurements.

| Folder | Independent entry points |
| --- | --- |
| preparation | Prepare full readable recordings; select analysis time ranges separately |
| offline_tools | Online replay, independent cap study, refinement, references, labels, descriptors, isolated test-variant specification/build |
| failure_tests | Nine separate A6 scenario scripts; each uses the actual wrapper driver |
| checks/termination | 01 cap/termination; 02 timeout |
| checks/replay | 03 replay equality; 04 genuine stored-prefix equality |
| checks/labels | 05 label reproducibility |
| checks/failures | 06 assessment of the nine traces |
| checks/cost | 07 physical cost; 08 costate sign |
| checks/residuals | 09 stopping-residual mapping |
| checks/references | 10 coverage; 12a refinement speed; 12b contraction |
| checks/plant | 11 plant invariant |
| checks/regularization | 13 NO_REGULARIZE neutrality |
| reporting | Thirteen-row certificate, campaign JSON/Markdown, A8 CSV/column contract writer |
| plotting | Separate existing offline-trial plots and explicit measurement-column plots |

## Data flow and execution boundaries

Raw input -> clock/state inspection -> verified in-memory converter -> existing
canonical importer -> cached warm/cold online outputs -> pinned references -> labels
and explicit descriptor tables -> independent evidence checks -> certificate.
The same cap/reference outputs can feed multiple checks: do not repeat solves.

All native execution/build options default to false. The implementation was tested
with synthetic measurements only. Neither enabling a flag nor supplying a string
is evidence of authorization, state semantics or synchronization.
Current unresolved timing gates and unreadable recordings remain in the saved plan.
Do not replace missing incoming duals/slacks with returned values. Errors remain
attached to their record/start and stay in denominators.

Preparation preserves original timestamps and row indices. State mapping and
cross-device clock basis must be established from actual setup evidence. Multiple
running intervals and truncated endings are retained. First recorded solver sample
after a boundary is an acquisition observation, not proof of the first solve.

## Example: evaluate a saved objective

```matlab
evidence = savedCapEvidence; % See the concrete contract, not an inferred dataset.
outputFolder = "";          % In-memory evaluation only.

result = ecu.s3b.checks.checkCapTermination(evidence, OutputFolder=outputFolder);
```

Only explicitly supplied output folders cause writes. Use
dataRoot/S3b/analysis/<recording>/... or analysis/campaign/..., never RECORDED_DATA.
Each objective overwrites only its own named JSON/CSV/Markdown files; no UUIDs,
timestamp folders or recursive cleanup. Plot functions never run analysis or save.

Reusable implementation functions live under src/+ecu/+s3b. The existing numerical
layer remains in ecu.offline_analysis. The converter only gained SaveOutput=false;
its existing default export behavior and decoder calculations are preserved.

## Current readable preparation contract

[Prepared-data usage and manual Stopping-analysis code](../../data/S3b/analysis/PREPARED_DATA_GUIDE.md).
run_prepare_recordings now saves complete *_readable.mat records, not inspection
summaries alone. Missing state 4 after state 3 aborts
the batch in preflight. Maneuver mode includes all recorded Running and Stopping;
there is no fixed 12-second cap or clock-alignment approval gate. A capture ending
in Stopping retains its recorded tail with StoppingExitObserved=false.

prepareRecording returns the full readable record. Its record.preparation metadata
supplies Boundaries and Task2Boundaries; jobTiming exposes all three actual tick
channels. selectTimeRange provides all/maneuver/task2/custom views in memory and
rebuilds decoded views consistently. Pass record.preparation to later tool functions.
This current contract supersedes historical inspection-only descriptions above.

## Readable cap-study runner

run_cap_study.m now connects the readable file/config/time-mode variables directly
to runCapStudyFromReadable. It returns result (study/readiness) and inputs (full
record, selected view, imported frozen Records and config). With allowExecution=false
it imports only and does not create a solver or files. The cached online build
already exists; create_solver is reused only on enabled execution. allowBuild=false
prevents an unexpected rebuild. Confirm the supplied config matches the capture.
The fresh input-only import does not require old returned-prediction channel names.
See the preparation report for the actual output-versus-initialization distinction.

## Recording and sample batch entry points

Every run script now discovers all prepared recordings beneath
`dataRoot/S3b/analysis/*/preparation/*_readable.mat`. Preparation and cap study
retain their existing batch implementations. The shared `run_s3b_recordings`
function returns one summary entry per recording, retaining every case result
and error; it does not create dummy recordings or run other objectives.

Online replay, references and frozen-record preparation automatically import all
samples in the selected time range from each readable recording using the existing
importer. `sampleIndices=[]` means all selected samples. Warm/cold settings and
execution/build flags remain explicit script inputs. Replay/reference functions
already iterate every imported sample and requested start. Supply matching solver
handles before enabling execution; calculations and solver profiles are unchanged.

Other objectives require their actual evidence, iterates, driver or measured tables.
Their scripts load `<recording>/inputs/<script_name>.mat`, containing a nonempty
`inputs` struct array. Each element is one sample case, or one intact cohort when
the check requires aggregate evidence. Its fields use the script's input variable
names and override the defaults at the top of the script. All elements are run;
there is no first-sample selection. Missing input files remain explicitly blocked.
This wiring does not derive missing evidence or claim that raw data contain it.

Example for `run_check07_cost_value.m` (save only genuine measured evidence):

```matlab
inputs = struct('evidence',num2cell(measuredEvidence));
inputFolder = fullfile(recordingPath,"inputs");
if ~isfolder(inputFolder)
    mkdir(inputFolder);
end
save(fullfile(inputFolder,"run_check07_cost_value.mat"),"inputs");
```

Use an array of `inputs` for independent refinements, or a scalar inputs struct
with an array in `z`; the runner expands all z entries. Saved offline plots expand
all `results.Trials`, including each sample/cap/start combination. Measurement-table
plots use the entire supplied table. Cohort checks, certificates and campaign tables
retain their complete arrays; splitting those into isolated samples would change
S3b acceptance criteria. Failure scenarios use every supplied driver/input case.

Export-capable study/check scripts expose `outputFolder` in the top inputs block.
It defaults to `recordingFolder` (the central S3b analysis root); set it to `""`
for in-memory results only. The script setting overrides saved input paths.
Per-case exports use `<outputFolder>/<recording>/<script_name>/sample_000001/`,
etc., avoiding cross-recording or cross-case overwrites. Cap study exposes the
same root setting and uses `<outputFolder>/<recording>/offline_tools/cap_study/`.
Choose output roots beneath `dataRoot/S3b/analysis`; raw recordings stay protected.
Plot-only and solver-build entry points retain their existing export/build behavior. No analysis was executed while adding these batch loops.

## Shared saved study samples

Run `run_prepare_selected_records` once after readable preparation. It saves
`<recording>/selection/<recording>_selected_records.mat` and
`selection_summary.md`. Each file contains all recorded status-2/4 problems and
up to ten status-0 problems with recorded obstacle activity or a horizon encounter.
An encounter means the recorded predicted station falls within an obstacle's
longitudinal safety-ellipse semi-axis at a horizon node. No guessed distance
threshold, warm-start trajectory as output, or solver execution is used.
Activity uses the existing constraint expressions, returned state trajectories,
recorded lower bounds and slacks. Missing activity evidence remains unavailable.
Active successes are preferred; remaining encounter successes are sampled from
ordered time strata using the saved seed. Shortages are reported, never padded.

Applicable scripts now load these saved frozen records instead of importing every
sample. Empty sampleIndices means all saved selected records; a supplied index is
an original source index and must belong to the saved selection. Missing or stale
selections stop the study; there is no fallback to all samples. Selected Config
must match the requested solver configuration. Reprepare after changing readable
files or the selection time mode. Cap study checks selection availability before
creating a solver. Online replay/reference reuse selected Records directly.

Use `selected = ecu.s3b.preparation.loadStudySelection(recordingFolder)`;
`selected.Records` contains the complete frozen problems, `selected.Samples` the
original indices/native times/status/reasons, `selected.Config` the configuration,
and `selected.JobTiming`/`selected.Task2` the preserved native clock data.

Saved refinement inputs and warm/cold reference pairs are restricted by their
embedded Record.Index. Saved plot trials are restricted by SampleIndex. Aggregate
check/descriptor/reporting input cases must carry `RecordIndices` identifying
original selected samples; incompatible or unidentified evidence is blocked,
never silently sliced into a misleading cohort. Future evidence producers should
save those indices alongside their measurements. Failure-injection scenarios,
standalone cost/build checks, and full-run plant-invariant checks remain separate;
the plant invariant must inspect the original full-run evidence.

## Refinement from saved online replay

`run_refinement` now calls `runRefinementBatch` directly. No manually assembled z
or `inputs/run_refinement.mat` is needed. It discovers saved selections, loads
`<onlineReplayFolder>/<recording>/<replaySubfolder>/online_replay.mat`, and matches
every selected problem and requested warm/cold start to the saved replay grid.
The default replaySubfolder is `run_online_replay/sample_000001`, matching the
online-replay batch output. Configure it explicitly for another saved case.

`loadRefinementInputs` checks source Index, complete frozen Record, configuration,
start identity and final iterate cells (x/u/z/pi/lam/sl/su). It builds z from the
selected problem and final genuine offline online-replay iterate. A missing,
failed, mismatched or nonfinite replay remains blocked; it never reruns online
replay, substitutes initialization guesses or falls back to all samples.

One explicitly chosen reference profile is reused for the batch. A supplied
referenceSolver is retained; otherwise the existing create_solver factory is
called once when execution is enabled. allowBuild=false prevents compilation on
a missing/incompatible reference cache. A setup failure is retained without
repeated factory attempts. No solver is constructed with allowExecution=false.

Saved refinement outputs use `<outputFolder>/<recording>/run_refinement/`
`sample_<original_index>/<warm-or-cold>/refinement.mat`. Returned result has one
row per selected sample/start, including blocked/missing cases. Native refinement
calculations are unchanged. This wiring was checked without building or solving.

## Console progress and summaries

Every run entry calls `ecu.s3b.support.runWithProgress`. That wrapper reports the
objective start, elapsed operation time, result status counts and retained errors
without displaying trajectories or changing returned results. Selection summaries
also show counts for statuses 2/4/0 and any success-sample shortage.

The reusable `reportProgress` function is called by recording/case loops and the
online-replay, cap, reference, refinement and label loops. Messages identify the
current recording, original sample index, warm/cold start and cap where applicable.
Updates are bounded to approximately five-percent steps, plus start/completion.
`reportRunSummary` handles final reporting separately from calculation code.
No solver, data generation, plotting or analysis is required to validate these
console helpers. No numerical calculation or output-data format is changed.

## Reference workflow from saved replay

`run_reference` now loads saved selections and the matching online-replay MAT for
both starts. Its top-level path/profile/build/output options follow run_refinement.
Both entries share runSavedReplayStudy for batch orchestration and the existing
saved-replay matcher. No manually supplied records, onlineResults, configSource,
inputs/run_reference.mat or online-solver handle is needed for this path.

Reference calculation remains in ecu.offline_analysis.reference_for, reached via
the existing references adapter with Online explicitly supplied. This is the same
A9.2 workflow used by scripts/offline_analysis/run_scalexio_reference_analysis.m;
no branch/refinement/fallback algorithm is copied into the batch function. Online
solves are never rerun because a cached result is missing; that job is blocked.

One reference solver is reused. A failed setup is reported without repeated build
attempts. Every selected sample/start remains in the returned summary, including
missing or mismatched inputs and calculation errors. Nonfinite online final values
remain blocked for standalone refinement; reference processing may pass a complete
nonfinite iterate to the existing A9.2 fallback logic without changing that logic.
Outputs use <outputFolder>/<recording>/run_reference/sample_<original_index>/
<warm-or-cold>/references.mat. Progress remains at batch level, avoiding duplicate
single-sample messages. Validation uses synthetic saved-output matching only; no
solver construction, replay, reference solve or recording-data generation is run.

## Labels from saved reference pairs

`run_labels` now discovers saved selected-record files and pairs the warm/cold
references for each original sample. Configure referenceFolder/referenceSubfolder
at the top of the script. The default input files are
`<referenceFolder>/<recording>/run_reference/sample_<original_index>/`
`warm/references.mat` and `cold/references.mat`.

`loadReferencePair` validates the saved output grid, original frozen Record,
Config and start, and checks reference solver settings agree when available.
Unresolved reference outcomes remain valid inputs to existing label logic;
missing or failed computations remain blocked with their error. No new reference
or online solve is invoked to replace a missing file.

`runLabelsBatch` calls the existing labels/make_labels implementation and retains
one aligned output slot per selected source index, including blocked/error slots.
Progress shows recording/pair loading and label calculation. The returned summary
has RecordIndex, Status, Error, Recording, OutputFile, Labels and History.

Results overwrite `<outputFolder>/<recording>/run_labels/labels.mat` and its JSON
manifest. Measurements.RecordIndices maps each Tables/Histories/Errors/Statuses
entry to the original selected sample. The MAT file retains missing-input errors
as well as successful labels. Empty outputFolder means in-memory results only.
No inputs/run_labels.mat or manually assembled pairs are needed for this entry.
Code validation uses small synthetic pairing fixtures, without running labels on
recordings, building a solver, solving or generating scientific data.

## Recorded descriptor wiring

run_descriptors now loads selected problems AND their full readable recording.
It reuses the canonical importer, parameter_layout, constraint_bounds,
constraint_expressions, reference_metadata activity rules, and descriptors.
It does not use saved offline solutions as controller history or run any solver.

Scene/launch features use frozen stage-zero data. Time is relative to Running
start; five-state X0 is unchanged, with station recorded separately from P.
Friction is recovered only from agreeing recorded envelope bounds using
constraint_bounds(mu=1). Recorded roadFamilyId supplies family; recording identity
supplies instance. Keys are not predictor columns.

DS2 pairs recorded command_hold planUsable with warm-start jobTickPrev and matches
it against full-history launch jobTick. Only an earlier job assessed by the current
launch in the same maneuver is used. The previous selected sample, status==0 and
future outputs are never substitutes. Iterations, cap and final residuals come from
that recorded solve. Activity now follows the accepted temporary initialization proxy: recorded X/U
guesses plus matching before-solve slacks. Unknown entries stay invalid, so missing
counts remain NaN. See S3B_ACTIVITY_DATA_POLICY.md for the future approval rule. Activity changes require the immediately
preceding observed consecutive job. Missing history does not imply zero changes.

The explicit descriptorSignalMap identifies channels. Optional speeds,
acceleration and prediction-error norm need verified channels. Speed can also come
from a unique active traffic slot matching BOTH obstacle station and offset exactly.
No nearest role matching, inferred acceleration, guessed prediction-error timeline,
shifted guesses as returned trajectories, or future interpolation is used.
Native clocks are not rounded; scalar channels are held from their last past value.

Results save to <recording>/run_descriptors/descriptors.mat plus manifest.
Measurements.Table holds keyed features; ColumnSets defines DS0/DS1/DS2;
Availability reports complete rows and missing features. history_reason identifies
past-data limitations. Summary shows DS0/DS1/DS2 complete counts per recording.
Unknown columns remain NaN, not fabricated values; downstream analysis must respect
availability. This task validates synthetic fixtures only; user runs generation.

## Temporary activity-data decision

Follow [the accepted temporary activity-data decision](../../docs/data-and-analysis/S3B_ACTIVITY_DATA_POLICY.md) for guess-based activity and the required user approval before switching to verified returned trajectories in new recordings. The temporary proxy is now implemented in recordedActivityRows; its provenance is retained in descriptor tables. Switching to new returned-plan data still requires user approval.

Temporary activity proxy implementation (2026-12-07): activity_source and
activity_slack_source identify recorded guesses with incoming slacks. The earlier
job's original sample/time, job tick and recorded shift remain traceable. No shift
is undone and no later guess is reassigned to a different problem. Both activity
counts and activity changes use the same initialization-based definition. Candidate
returned-output coverage is reported without automatically changing this policy.

## A8 writer from saved labels and descriptors

`run_write_tables` now loads each saved selection, `<recording>/run_labels/labels.mat`
and `<recording>/run_descriptors/descriptors.mat`. Roots and subfolders are explicit
script inputs. No inputs/run_write_tables.mat or manually assembled tables are
needed. The existing writeTables implementation remains the export layer.

assembleStudyTables matches original source indices, recording keys and exact
native label times. It requires one warm and one cold row for every selected
sample, rejects failed/missing inputs and does not silently export a reduced
cohort. Extra unselected study rows are not exported. Descriptors supply the saved
family/instance keys. Saved splits are preserved; script split defaults to the
explicit `unspecified` marker only when no split is stored. No training/evaluation
assignment is inferred from filenames.

Saved epsilon/rdiag/obs histories at iterations 0..60 are copied into the A8
wide columns eps_0..60/rdiag_0..60/obs_0..60 without recalculation, interpolation
or filling NaNs. Missing telemetry, temporary activity-source metadata and saved
availability/reasons are retained in descriptors. ColumnSets remains unchanged;
provenance and availability are not added to predictor sets.

When the user runs the script, output is recording-specific:
`<outputFolder>/<recording>/run_write_tables/labels.csv`, `descriptors.csv`,
`descriptor_columns.json` and the existing tables.json manifest. Empty outputFolder
performs in-memory assembly/schema validation only. Progress and final summary show
recording, label/descriptor row counts, incomplete descriptor rows and errors.
This wiring was implemented with synthetic in-memory validation only: no real
exports, analysis, label/descriptor generation or solver execution.

## Saved-evidence checks 01, 04, 09, 05 and 12a/12b

These six entry points now call runSavedCheck. No manual evidence MAT files are
needed. recordingFolder identifies the selections, studyFolder contains existing
study outputs, and outputFolder controls reports. The cohort is all persisted
selected samples from the single recorded road family, with unique IDs formed as
<recording>:<original_index>. Metadata comes from roadFamilyId, not filename guesses.

- 01 reads cap_study.mat. Hard eligibility requires an observed longer cap-200
  run with status 0/2 and more than ten iterations; status 2/4 selection alone is
  not eligibility. Existing cap/count/status comparisons and ten-hard minimum stay.
- 04 pairs genuine cap-3/cap-10 stored iterates with cap-200, including iteration
  zero. It never reconstructs a prefix from separate solve endpoints.
- 09 reads saved online Statistics/Status/Iterations and saved SolverOptions
  tolerances if available, otherwise saved online Config.tolerance. The source is
  recorded; the current cache is not substituted. Differing tolerances are blocked.
- 05 compares saved labels/histories against an independent make_labels call on
  the matching saved warm/cold reference pair. It does not compare a file to itself
  or rerun solves. All iteration-history values/NaNs enter exact equality.
- 12a/12b use saved reference_for Continuation statistics (the refinement from the
  last online iterate) and actual accepted reference Metadata.Rows at internal
  obstacle stages. They do not use the temporary descriptor guess proxy to decide
  reference eligibility. Unknown/unresolved activity or absent continuation is
  retained as missing input rather than declared inactive. The five-iteration
  threshold, ten-eligible minimum and descriptive contraction formula are unchanged.

Warm and cold results are evaluated separately, not counted twice toward sample
minimums. Check 05 is paired. Numerical helper equations/tolerances remain intact.
An explicit selected_records cohort replaces the fixed four-family coverage gate
for 04/05. The common gate also supports that explicit policy for 03/10, but those
entry points still need their saved-input adapters. Evidence without an explicit
policy retains the original four-family/count checks.

Missing or failed source inputs remain listed in InputErrors; they never cause
new solves. Partial input coverage cannot be reported passed. Reports use
<outputFolder>/selected_checks/check_<id>/<warm|cold|paired>/<id>.json. Progress and
summary show selected/tested counts, errors, status and path. BuildIdentity is not
invented when older saved studies lack build provenance; certificate provenance
verification remains separate. Default saved paths are cap study under
<recording>/offline_tools/cap_study, online replay under run_online_replay/sample_000001,
reference results under run_reference/sample_<index>/<start>, labels under run_labels.
Implementation validation is synthetic/code-only, without real study execution.

## Check 02: dedicated desktop timeout experiment

`checks/termination/run_check02_timeout` loads saved selections and their matching
`offline_tools/cap_study/cap_study.mat`. Hardness is measured: saved cap-200 status
0 or 2 with more than ten iterations. Recorded status 2/4 alone is insufficient.
By default one hardest selected case per recording per warm/cold start is used;
set hardSamplesPerRecording=Inf for all eligible cases. No eligible or missing
saved evidence produces an explicit blocked row; no replacement study is run.

The existing create_solver profile test_timeout reuses a separate eo_test_timeout
cache under LOCALAPPDATA/ECUControl/offline/test_timeout. Its 2 ms ZERO timeout,
online SQP options and iteration budget are checked before solving. allowBuild
defaults to false; a missing/mismatched build is reported without building or
repeated factory attempts. The entry script enables execution when the user runs
it; the reusable helper defaults to disabled. No normal/reference cache changes.

Each chosen frozen problem is reset/initialized through replay_setup and executed
once through solve_record. Native solver time and MATLAB wall time around solve()
(excluding readout), both overruns, raw status, iterations, actual options, returned
iterate, source record/config and hard-selection provenance are saved. ZERO checks
occur at solver checkpoints, so this is not a guaranteed hard 2 ms wall-clock limit.
Status 7 exercises timeout; another stop remains unverified for timeout coverage.
An unusable returned candidate does not itself fail the timing-evidence check.

The returned candidate is assessed for existence, finite full iterate, hard input
bounds and nonfailure reason using A6. This desktop assessment is explicitly marked
TargetWrapperObserved=false: it does not certify live wrapper hold/delay behavior
or replace failure-test 03. No returned trajectory is fabricated from warm guesses.
Recording-based outputs overwrite only their own timeout experiment/report at
<outputFolder>/<recording>/checks/check_02/sample_<original_index>/<warm|cold>/.
Progress and final summary retain errors, timings, timeout/usable flags and paths.
Implementation validation uses small synthetic fixtures only; no build or solve.

## Checks 10/11 and separate reference variants (2026-12-08)

run_reference now visits both profiles, warm and cold, reusing existing saved
online results and reference_for calculations. It saves each variant independently
under <recording>/run_reference/<reference_mirror|reference_project>/sample_<index>/<start>.
No existing saved study is moved/deleted. Actual generated solver options are
verified against the requested profile before execution; building remains disabled
unless explicitly enabled. read-only wiring/validation never calls this runner.

run_check10_reference_coverage loads all persisted selections for the one-family
cohort. It pairs both variants and starts by original source record/config/start,
verifies actual saved options, and uses actual attempted/accepted reference-row
metadata for obstacle activity. Legacy run_reference/sample_<index> files are only
candidate inputs: their options must match the requested variant. Missing PROJECT
results are reported, never inferred from the PROJECT solver cache or generated
implicitly. Unresolved outcomes remain in the denominator; unknown activity has
its own stratum. Missing pairs or unknown activity prevent a complete pass.

The selected-cohort gate uses the actual saved IDs/count, retaining the original
four-family/100-record gate for legacy evidence. This is explicitly a one-family
study, not completion of the assignment's four-family pilot. The report contains
CampaignChoice: most resolved across paired warm/cold trials, then lower mean
iterations (exact tie MIRROR). It flags warm resolution below 80% for the ordered
A5 fallbacks; it does not run them or switch variants per record. The recommendation
is saved in the check report; campaign files are not silently overwritten.

run_labels exposes referenceSubfolder for the chosen profile. Saved checks 05/12a/12b
accept ReferenceProfile (default MIRROR) and prefer separate variant paths, with
legacy candidate lookup retained. Existing labels and descriptor files are not
regenerated automatically when a campaign variant changes.

run_check11_plant_invariant reads every full prepared recording, not sparse selected
samples. Its editable signalMap identifies actual plant vx, vy, theta (road-relative),
reference speed, independently integrated speed error, and low-speed-rule flag,
with explicit SI scale factors. Solver launch-state channels are not substitutes.
Default names other than known ego_vx_kph describe the required plant-channel
contract; if absent, the recording is blocked with the missing identity. Configure
the map to the actual recorded channels rather than inventing data. Dynamic channels
must have identical native timestamps; only explicitly declared scalar Constant
signals can be broadcast. No interpolation, rounding or clock shifting is used.
Low-speed flags stay active after the first true sample. not_applied is an explicit
backend-policy declaration, never a fallback for missing telemetry.

The invariant formula and 1e-9 m/s threshold are unchanged. A pass requires nominal_A3
plant provenance and independent speed-error history. ASM/derived/unknown histories
can supply descriptive drift but remain unverified; an algebraically constructed
identity does not certify the nominal plant. Default script settings reflect ASM.
Reports save under selected_checks/check_10/paired and <recording>/checks/check_11.
Both scripts keep progress, summary and errors; empty outputFolder disables writes.

## Check 13: selected-sample regularization neutrality

run_check13_regularization_neutrality pairs every persisted selected source sample
with its saved online_replay.mat output. It uses the existing create_solver profile
test_no_regularize, isolated under LOCALAPPDATA/ECUControl/offline/test_no_regularize.
No normal/MIRROR/PROJECT cache or configuration is changed. allowBuild defaults to
false; missing builds are reported without repeated factory attempts. The entry
script enables execution when explicitly run by the user; the helper defaults off.

Each test uses replay_setup for the same frozen problem, restores the genuine saved
online iteration-zero snapshot with restore_iterate, verifies exact restored
initialization before solving, and calls solve_record once at cap 200. It never
uses a refined solution or the last online iterate as this test's initial guess.
Raw numerical failures remain compared/reported; exceptions/missing replay data
remain listed per recording/sample/start rather than silently dropping rows.

Actual test options must match the selected online baseline except NO_REGULARIZE.
When actual online SolverOptions were saved, all options must agree after replacing
regularize_method. Older saved replays without options may be compared against the
saved Config baseline, but cannot pass settings provenance: their reports remain
unverified when otherwise equal. Future onlineReplay outputs now retain actual
SolverOptions; old files are not modified or regenerated automatically.

Warm/cold reports are separate. Each needs at least 20 unique recording/sample IDs,
complete inputs and verified original options for a pass. The existing physical
input comparison, scales [9000 9000 6000], count equality, status policy and absolute/
relative constants 1e-6 are unchanged. Every failed sample retains both statuses,
counts and the failure/equality mask. No online setting is changed automatically.
The one-family cohort is explicitly identified rather than described as a full
four-family pilot. Progress and summary show compared, missing and unverified counts.

User-run outputs overwrite their own selected_checks/check_13/<warm|cold>/ bundle:
13.json and no_regularize.mat plus manifest. The raw bundle references original
replay files rather than copying their large online iterate histories. Empty
outputFolder or disabled execution makes no files. This implementation was validated
only with synthetic in-memory fixtures/static checks; real evidence is still pending.

## Check 08: selected-reference costate-sign calibration

run_check08_costate_sign loads persisted selections and their saved reference results
through the same variant-aware lookup as check 10. Set referenceProfile to the fixed
campaign choice. A base must be resolved (not ref_loose), have four residuals <=1e-10,
complete finite final iterates, actual constraint-row metadata and verified reference
options. Exact frozen record/config/start identities are checked. Missing, unresolved,
wrong-profile or malformed bases remain listed as blocked inputs; no new base solve
is generated. The chosen reference cache is reused; automatic building defaults off.

For the current five-state physical-input baseline, each chosen record/start uses
ten refine calls: +/-1e-3*[1 .1 5 1 .5] in the launch state. Every call starts from
the same saved base reference final iterate. Parameters, references and bounds stay
frozen; only the chosen X0 component changes. The test solver's actual options must
exactly match the base's saved options, including any explicit fallback configuration.
Supply a matching ReferenceSolver handle when the default profile cache differs.
No per-record variant switching, base recomputation, retries or solver-option changes.

Each perturbed result must resolve to 1e-10 and preserve every actual base inequality
row's Stage/Name/Side/State. Rows are matched by identity, not order or aggregate
activity counts. Unknown/duplicate/missing rows, changed active sets, inaccurate
solutions and exceptions remain visible per state/direction and exclude that record.
No temporary guess/slack activity proxy is used for this calibration.

Raw stage-0 lam is decoded using the saved slack count and current stage layout:
lower state multipliers - upper state multipliers. It is not the existing signed
controller telemetry field. The finite-difference equation, scales, relative error
threshold 1e-3 and minimum ten eligible records remain unchanged. Warm/cold are
reported separately with unique recording/source IDs. All selected samples are
attempted when the user executes the script; insufficient eligibility stays unverified.

The result documents the five-state baseline row scope (no terminal inequalities),
not full six-state Version-5 conformance. The sign is recorded in the check report;
campaign/controller sign conventions are not silently changed.
Progress/summary show selected, attempted, eligible and missing inputs. Outputs are
selected_checks/check_08/<warm|cold>/08.json and costate_sign.mat plus manifest.
The MAT retains perturbed solve evidence and source-reference paths. Empty outputFolder
or disabled execution writes nothing. No solver/build/analysis execution is performed
as part of implementation validation; only small synthetic fixtures/static checks.

## Superseding ASM check-11 definition (2026-12-08)

For ASM, A3 explicitly defines v_error = vx*cos(theta)-vy*sin(theta)-vr. The source
adapter and check now reuse ecu.model.asm_speed_error. Curvature remains relevant
to road geometry, but no curvature denominator enters this speed-error definition.

run_check11_plant_invariant defaults to ASM mode and maps raw recorded identities:
measurement.vx, measurement.x[3] (vy), measurement.x[1] (psi), measurement.x[2]
(logged speed error), all under /ASM_adapter; signal1[0] under /Horizon_prep is the
current speed target; solverInputs.parameter_traj[2] under /assemble_problem is
node-0 psi_pvr. theta = psi + psi_pvr is used inside sin/cos, so heading wrapping
does not require an invented time/angle adjustment. The map uses explicit SI scales
from the source interfaces; empty recorder Unit fields do not supply those units.

Extraction reuses descriptorSignal and requires the same native Device, XIndex and
exact timestamps for every channel. No interpolation, cross-device pairing, scalar
broadcasting or sample rounding. Missing/ambiguous channels block extraction.
Nonfinite samples remain visible and prevent complete coverage; finite conversion
mismatches fail against conversionTolerance_mps (explicit default 1e-9 m/s).

The report's CheckKind is asm_speed_error_conversion, with maximum absolute error,
compared/nonfinite counts, explicit tolerance and NominalInvariantCertified=false.
It can pass the ASM conversion comparison; it does not claim an independently
integrated nominal-plant trajectory was tested. ASM's algebraic definition does not
require a low-speed exclusion flag. Its absence is recorded as information, not
fabricated as a false flag or used to block this ASM-specific comparison.
Nominal mode keeps its existing c-c(1), 1e-9 and low-speed-policy requirements.

This supersedes the earlier placeholder-map/always-unverified treatment of ASM.
All full prepared recordings are checked when the user runs the script; selected
sample lists are not used for check 11. Progress/summary now identifies the check
kind and conversion error alongside the separate nominal drift column. Existing
recording-based output paths remain. No old data is rewritten and source correction
does not update an embedded model or a previously built target binary.

## Observational one-family certificate and campaign

run_instrument_certificate and run_campaign_summary now load saved objective JSONs
and the persisted selection/cohort metadata. No manual inputs/<objective>.mat files,
solver handles or numerical reruns are required. They reuse the certificate and
campaign writers and the selectedCheckCohort loader. Both report failure, blocked,
unverified and missing evidence; they never turn a source implementation test into
a measured certificate result. The saved-report loader ignores generated report
bundles and checks source files do not change while being read.

Output is reporting/<first_recording>_to_<last_recording>_<count>_recordings/ under
S3b/analysis. Existing raw inputs/study reports are untouched. The certificate has
ObservedStatus (the saved outcomes) and verification Status (coverage/provenance
gates). Warm/cold, per-record timeout/ASM results and both 12a/12b subchecks are
aggregated rather than requiring one file per ID. Missing 12b cannot hide a 12a
failure. Measured numbers and individual source links are included. Missing original
BuildIdentity is not fabricated from a current source hash; observed passes remain
visible even when certificate verification is unverified.

campaign_v1.json and campaign_sheet_v1.md describe the actual one-family cohort,
selected original IDs/seed/time modes, saved configuration, frozen geometry, source
hashes and saved check outcomes. Unestablished initial input, splits, warm-up,
fallback/variant choice, historical run fingerprints and analysis defaults remain
explicit unknowns. Current source/environment snapshots are labelled as reporting
provenance, not historical binary or timing proof. The campaign is not frozen and
does not claim the assignment's full four-family/six-state pilot.

saved_reports_snapshot.json preserves the exact read observations and their report
hashes. fingerprint.json describes the report environment/source snapshot and missing
historical fingerprint fields. A source adapter correction does not change old
recordings or target binaries. Failures such as check 12a stay in the certificate
and campaign; this reporting step performs no investigation, filtering or reruns.
Empty outputFolder makes no final files. runSavedReporting returns rendered text
artifacts as well, allowing permission-respecting staged publication.

## Check 03: recorded-output replay equality

run_check03_replay_equality now uses runSavedCheck for the persisted one-family
selection and both requested starts. It loads the saved online replay, optional
cap-study grid, and exact native recorded solverInputs.iter_cap. RecordedIterations
is never used as a substitute for the cap. Cap-200 online replay is preferred when
its Initialization.Cap verifies the cap; otherwise a matching explicit saved cap
study is used when available. Other logged caps require a matching saved cap trial.
Missing caps/trials do not trigger solver construction or replay.

The pair requires actual complete returned record.RecordedIterate (x/u/z/sl/su/lam/pi)
and the same frozen record/config/start. This is an optional explicit returned-data
contract for recordings that genuinely provide it; the current partial SCALEXIO
importer does not populate it. RecordedX/U with missing nodes, lam0 alone, incoming
InitialIterate or shifted warm guesses cannot fill it. Such records remain blocked
with a per-sample reason, even though the runner is wired. Available-entry comparison
reuses compare_recorded and is retained as PartialComparison, never a certificate pass.

Recorded incoming x/u/sl/su/lam/pi must be complete and equal the saved replay's
genuine iteration-zero snapshot. No algebraic states exist in this baseline, so z
is dimensionally empty. A canonical cold counterfactual does not certify the logged
solve when its initialization differs. Filename warm/cold labels are not used as
proof. Existing compare_iterates scaling and 1e-9 equality constants are unchanged.

New replay_setup metadata records Cap after setting the runtime limit. Older online
files with no cap stamp remain unverified unless a matching persisted cap-study
trial supplies the explicit cap identity. No old file, selection or solver cache
is modified/regenerated by this wiring. Vector/container orientation is canonicalized
for comparison only, without filling absent or nonfinite data.

Reports save under selected_checks/check_03/<warm|cold>/03.json. They include exact
input issues, InputAvailability, partial diagnostics, initialization/cap flags and
the existing numerical comparison fields. Missing selected coverage prevents a pass.
The saved observational certificate/campaign is not regenerated by this code task.
