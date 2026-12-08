# S3b fresh SCALEXIO data: preparation and individual objectives

Date: 2026-12-07. Status: implementation added; synthetic validation passed; native/recorded evidence gates remain open.

## Authority and boundaries
Follow AGENTS.md, docs/policies/AGENT_WORKFLOW.md and canonical MATLAB standards.
Read requirements.md S3b pages 33Ã¢â‚¬â€œ34 and the implementation-baseline-and-deviations
register together. Preserve current five-state/N40 numerical behavior, including
DEV-09 failure-policy and DEV-10 initialization deviations; this work does not
correct or certify those differences. No solver execution, replay, simulation,
MAT/CSV export or plot generation is authorized in this phase. Only targeted
preparation tests and read-only inspection of raw inputs are authorized.

## Accepted design
Raw inputs: data/S3b/RECORDED_DATA (13 warm/cold recordings, including glitch runs).
Keep originals immutable. Later derived data: data/S3b/analysis/<recording>/ with
preparation, offline_tools, failure_tests, checks and figures; campaign-level
selection/check/report evidence under analysis/campaign. Names derive from inputs,
never UUIDs/timestamps; repeated objectives replace only their own derived output.

Entry scripts under scripts/s3b have assigned variables at the top and one call.
Separate preparation, offline_tools, failure_tests, checks, reporting and plotting
folders. Each reusable primary function has one objective in src/+ecu/+s3b; reuse
existing ecu.offline_analysis and SCALEXIO readers instead of duplicating kernels.
Related checks share topic folders; keep independent functions and measurements.

## Full sequence (implementation authorized; native experiments remain disabled)
1. Verify maneuver-state semantics and clock alignment before preparing windows.
2. Inventory, validate and prepare warm/cold native-clock recording views in memory.
3. Connect independent online replay, refinement, reference, labels and descriptors.
4. Implement independently runnable certificate checks:
   01 cap/termination; 02 timeout; 03 replay equality; 04 prefix equality;
   05 label reproducibility; 06 failure-trace assessment; 07 physical cost value;
   08 costate sign; 09 residual mapping; 10 reference coverage; 11 plant invariant;
   12a reference speed without active obstacles; 12b contraction with active obstacles;
   13 regularization neutrality. Retain required sample counts, seeds, families,
   thresholds and dedicated variants from the assignment; do not infer them from filenames.
5. Implement independent failure cases: QP failure, valid cap stop, valid timeout,
   nonfinite plan, input out of bounds, solver not called, first-call failure,
   consecutive failures, unknown status. Check 06 consumes these traces.
6. Aggregate instrument certificate and campaign reports; plotting stays separate.
Every objective returns passed/failed/unverified/blocked plus measurements/reasons
and source/configuration identities. Missing telemetry never becomes a pass.

## Preparation acceptance
Identify channels by exact source paths, not fixed Y indices. Verify state-code
meaning from model/installed definitions, retain every running interval, original
clock values and source indices. Establish XIndex/device semantics and coverage
before applying a common anchor; do not infer clock offset by nearest samples.
Maneuver-relative time is additional metadata, never an overwrite of native times.
Keep pre-maneuver context and failed data; do not interpolate solver inputs.
Warm/cold filename labels are inventory hints, not proof of incoming initialization.
Unknown state semantics or cross-device clock relationship blocks ready-for-analysis
status. Report the reason and retain inspectable raw clock summaries.
Use a small synthetic test for each new preparation behavior, then a compact
read-only audit across all recordings. No scientific result reproduction.

## Evidence, recovery and next step
MCP connection verified read-only on 2026-12-07 (R2026a Update 5).
Earlier representative rec1_030_warm inspection found state 5 -> 2 -> 3 -> 4;
state 3 at 1.206855009 s remains a candidate pending semantic verification.
Its solver clock first sample at/after that timestamp was 2.003840745 s; this
is not proof of a shared clock, a missed solve or a synchronization offset.
Existing VEOS converter uses first traffic-active solve, unsuitable as an
unverified maneuver-state anchor for these raw SCALEXIO data.
Next: verify state definitions and X clock metadata, then implement minimal reusable
read-only preparation helpers. Preserve unrelated files and dirty models. Recovery:
revert only this task's additions/edits; no raw recording modification is needed.

## Preparation inspection evidence â€” 2026-12-07
Six single-objective functions under src/+ecu/+s3b/+preparation plus the one-call
scripts/s3b/preparation/run_prepare_recordings.m and README were added. They
inspect raw data in memory only. The canonical frozen-input converter is not run
because the timing gates remain open. Existing converter, numerical kernels and
models were not changed. Native XIndex selection/schema checks reuse the established
reader pattern without calling export_scalexio_readable, which writes MAT/CSVs.

Read-only audit attempted all 13 inputs once in this phase. Ten were readable:
4 warm, 6 cold. Three failed MATLAB load with MATLAB:load:notBinaryFile:
rec1_029_warm.mat, rec1_032_warm.mat, rec1_047_cold.mat. Retained as explicit
errors, not dropped, repaired or repeatedly retried. The error does not by itself
establish corruption; raw files remain unchanged.

Observed first state-3 transitions (seconds on the maneuver clock):
| Recording | First observed 3 | Largest solver acquisition gap (s) |
| --- | ---: | ---: |
| rec1_030_warm | 1.206855 | 0.803373 |
| rec1_035_warm | 1.405727 | 0.807979 |
| rec1_037_warm | 1.444663 | 0.810470 |
| rec1_038_warm | 1.474695 | 0.864130 |
| rec1_039_cold | 1.557886 | 0.853130 |
| rec1_040_cold | 1.517928 | 0.843073 |
| rec1_042_cold | 1.513883 | 0.942881 |
| rec1_046_cold_glitch | 1.630929 | 15.527819 |
| rec1_048_cold | 1.870130 | 0.889392 |
| rec1_049_cold_glitch | 1.471905 | 0.874848 |

rec1_046 has another transition into 3 at 24.246915 s: retain both intervals.
rec1_049 ends with state 3 still active: retain the right-censored interval.
These are observed state codes, not independently confirmed current ASM enum labels.
The repository ModelDesk Start Trigger/Maneuver Start.xml defines POS_EDGE at 2.5
on Maneuver.ManeuverScheduler.Info.ManeuverState[]. This supports the 2->3 start
hypothesis but is historical project evidence, not a verified current capture setup.
ASM_Utils_lib is not resolved in the connected MATLAB session. Do not hard-code a
verified running-state default on that evidence alone. An asynchronous user
clarification requests the current state definition and synchronization setting.

rec1_030 native clock 2 is Platform_2/Periodic Task 1 (median ~1 ms); clock 4 is
Platform_3/Periodic Task 2 (median ~50 ms). Clock 4 has a gap from approximately 1.200468 s
(full native values retained in returned inspection) to 2.003840745 s.
No shared-event/synchronization evidence establishes a cross-device offset.
All readable inspections therefore remain blocked by default; no inferred crop,
interpolation, time shift, solver start or canonical replay record was produced.

Five synthetic preparation tests initially passed. Final targeted validation is
recorded below. Remaining gates: confirm current state mapping and clock basis,
then assess acquisition gaps before canonical frozen-input preparation. Investigate
unreadable input files only under a separately scoped request/evidence-based approach.

### Final scoped validation
On 2026-12-07, all five tests in tests/s3b/testDataPreparation.m passed after
clarifying the capture-boundary flag names. Code Analyzer returned zero issues
for six preparation functions, the entry script and the targeted test file.
The read-only all-record audit was not repeated after metadata-name/input-guard
edits; those edits do not alter loaded sample values or clock measurements.
No solver, simulation, replay, scientific MAT/CSV export or plot ran. Input files
were never written. Detailed source/configuration verification is still required;
this is an inspected preparation scaffold, not completed S3b instrumentation.
Next step: resolve the two explicit timing gates with current ASM/ControlDesk
evidence, then prepare canonical records using existing import/decoder functions.

## Scope update: implement remaining plan, 2026-12-07
User authorized implementation of every remaining objective. This supersedes the
implementation-only restriction on later phases, but does not authorize solver
execution, builds, result reproduction or target deployment during development.
Reuse existing numerical functions unchanged. Implement one-call scripts, explicit
measurement contracts, independent evaluators for all checks, nine injected-failure
scenario drivers, descriptor/label writers, certificate/campaign reporting and
separate plotting. Timing and missing-evidence gates remain enforced.

### Ordered implementation and acceptance
1. Shared result/provenance/output/cohort contracts and independent checks 01-13.
2. Existing offline-tool orchestration and guarded canonical input preparation.
3. Nine failure scenarios using an explicit real-wrapper driver; never certify a
   replacement policy or synthetic reference implementation as target evidence.
4. Individual entry scripts, reporting, plotting, README contracts and examples.
5. Synthetic contract/predicate tests and Code Analyzer only; verify protected
   numerical files unchanged. No complete scientific certificate is claimed.
Recovery: revert only files in this task; preserve earlier data and user changes.

## Remaining-plan implementation evidence — 2026-12-07

- [x] Independent entry scripts for offline replay, cap studies, refinement,
  references, labels, descriptors and dedicated test variants.
- [x] Fourteen independent check entry points: 01-11, 12a, 12b and 13, grouped
  by topic. Missing evidence is blocked/unverified; no scientific passes invented.
- [x] Nine individually specified A6 failure scenarios, candidate injection hook,
  actual-wrapper driver contract and trace evaluation. Synthetic traces never
  certify the target. The actual backend wrapper is deliberately not replaced.
- [x] Thirteen-row certificate, explicit campaign configuration/sheet writer,
  exact-column A8 label/descriptor writer and separate plotting entry points.
- [x] Reusable in-memory preparation through the existing converter with
  SaveOutput=false. Decoder mathematics and default export behavior are unchanged.
- [x] Large native studies have opt-in MAT artifacts and compact JSON manifests;
  no study artifacts were generated during development.
- [x] Existing create_solver reused for separately named test_timeout, test_cost
  and test_no_regularize profiles. Its configured installed v0.5.4 option source
  was inspected read-only after the class was unresolved on the live MATLAB path.
  Ordinary online/reference settings and all 36 other existing numerical files
  remain unchanged. Test overrides are part of the separate build fingerprint.

### Final scoped validation
Seventeen distinct new synthetic unit tests have passing latest-run evidence.
Tests covered missing-evidence gates, cohorts, cap outcomes, exact/prefix comparison,
label equality, cost/costate sign, timeout reporting, residual mapping, coverage,
plant invariant, reference speed/contraction, neutrality, nine failure predicates,
synthetic-provenance rejection, output guards, default-disabled native execution,
isolated option application and wrapper-driver exceptions.

Initial tests exposed prefix-coverage bookkeeping and empty-trace handling defects;
those were corrected and only affected tests rerun. The deliberately throwing test
callback required a named output-bearing fixture after MATLAB:maxlhs was inspected.
No unchanged full suites or previous recording audits were repeated. New S3b code
and objective tests have zero Code Analyzer findings. Three unchanged legacy
notices remain in the existing converter/factory (numel scalar check, fileattrib
and an old suppression); unrelated cleanup was not performed.

[Source hashes and validation summary](../../generated/s3b-implementation-validation-2026-12-07.json)
record the validated code, prior numerical-file hashes, intentionally extended
factory and remaining runtime gates. No native solver builds, solver calls,
simulations, target deployment, recording MAT/CSV exports or plots ran.

### Handoff and next runnable step
Read [S3b entry points](../../../scripts/s3b/README.md) and its measurement contracts.
Reuse the existing thirteen-record inspection evidence rather than reloading all
files. Obtain current ASM state mapping and ControlDesk synchronization evidence;
attach the dataset keys and actual-wrapper driver where required. Only after the
timing gates close, run the one-record in-memory preparation with a matching archived
configuration. Build/run native experiments only under a later explicit request.
This plan stays active until actual evidence closes the instrument requirements;
source implementation is not an instrument certificate or assignment completion.

## Recording documentation request, 2026-12-07
MCP reconnected read-only to MATLAB R2026a Update 5. User supplied the ControlDesk
state map: integer code 3 is Running (display interval 2.5-3.5); codes 2/4/5/6/7
are Init/Stopping/Waiting/Init Manual/Manual. The nominal simulation window is
12 seconds from each entry into Running. This resolves state semantics, not
cross-device synchronization. Document the mapping and source screenshot, then
inspect actual schema/ranges across the folder without solver execution.
Temporary one-goal inventory helpers reuse readRecording, describe_channel,
prepareRecording and inspectClock. Store only descriptive CSV/JSON staging
artifacts in the writable coordination workspace, then copy approved catalogues
to dataRoot/S3b/analysis/<recording>/preparation and write the canonical guide plus
a raw-folder README. No source recording, solver calculation or numerical result
is changed. Validate the small range helper synthetically before the new inventory;
this inventory is newly requested documentation evidence, not a repeated S3b run.

## Full readable preparation revision — 2026-12-07
User authorized this revision and superseded earlier inspection-only preparation,
fixed 12-second cropping and cross-device alignment gates for this dataset.

1. Process every supplied recording without filename-specific exclusions. Preflight every eligible
   input before writing. Missing the Stopping segment after a Running event
   raises an explicit error and aborts the batch before any output is written.
2. Save the complete readable record (all original channels/samples/metadata)
   as analysis/<recording>/preparation/<recording>_readable.mat; overwrite only
   that derived file. Reuse the existing converter through an extracted raw-data
   conversion core, not duplicated mapping or numerical code.
3. Maneuver selection includes the entire Running (3) and following Stopping (4)
   segment. End at the last recorded state-4 sample. If capture ends in state 4,
   retain all available stopping data and explicitly mark the exit as unobserved;
   never invent a physical exit time. A following non-4 sample establishes exit.
4. Preserve Task 2 counter/time and all launch/warm jobTick/jobTickPrev channels.
   Keep source identities/types; provide tick differences and nominal 0.05-s tick
   coordinates with reset flags. No model source was found proving the applied
   warm-start shift; do not claim tick differences as measured skipped executions.
5. Add reusable all/maneuver/task2/custom in-memory selection; regenerate decoded
   views from the selected native signals, retaining original row indices and
   timestamps. Never overwrite the saved full record with a selected view.
6. Validate only affected contracts using synthetic data, then one non-glitch
   recording (rec1_037_warm, which has an observed exit from Stopping), in memory.
   Do not run all recordings, solvers, simulations, labels or performance studies.
7. Write one usage report under data/S3b/analysis with variables/access/manual
   verification examples; update conflicting preparation guidance.

Read requirements S3b and retained baseline/deviations together. Numerical replay,
five-state dimensions, units, initialization and solver behavior remain unchanged.
Do not revive unrelated missing-file/path cleanup or repeat passed full checks.
Next: extract reusable conversion core and implement explicit boundary/job readers.

### Full-readable preparation implementation evidence
Implemented shared convertRaw/groupView extraction, full prepareRecording and
batch prepareRecordings, separate maneuverIntervals/task2Boundaries/readJobTiming,
central-root guarded readable saving, and all/maneuver/task2/custom selection.
All source values/types/metadata are retained. The three job channels now have
explicit readable names. Missing following Stopping aborts preflight before writes;
All supplied recordings are processed without filename-specific exclusions. No clock-alignment status is required.

Seven new preparation tests passed in their latest targeted runs; three affected
prior channel tests passed. Empty optional timetables exposed a datetime-row-type
edge case; it was fixed and only the two failed selection tests rerun. Twenty-two
affected MATLAB files were analyzed. All new preparation/conversion/test code is
clear; the existing channel mapper has the same 12 pre-existing scalar/style
finding IDs as its saved baseline. All 37 existing offline_analysis MATLAB files
remain byte-identical. No broad controller/model regression was run.

Exactly one non-glitch file, rec1_037_warm.mat, was prepared in memory. Its 9,744
channels/four clocks passed exact original-sample verification. Running starts at
1.444662742 s, Stopping at 13.447730887 s, last recorded Stopping sample 15.884848972 s.
Task 2 first observation after Running is 1.448277125 s, last in maneuver
15.852842949 s. Full Task 2 rows 290; selected rows 256. JobTick stays uint32,
current-minus-prev is one in this sample. Selected residual/QP histories exactly
match the native subset. The decoder has no complete horizon view for this sample;
initialization/history are available. This is explicit, not filled with predictions.

[Preparation report and Stopping-only code](../../../data/S3b/analysis/PREPARED_DATA_GUIDE.md)
define the current API. No prepared MAT was saved by verification; no full batch,
solver, simulation, labels or performance reproduction ran. Next: user runs the
runner with recordingFiles/saveOutput choices, reviews errors and exit-observed
flags, then loads the full record and selects an analysis interval. Real-data
solver readiness remains separate from readable-data preservation.

## Readable-to-cap-study wiring — 2026-12-07
User authorized the agreed plan: inspect existing online solver, wire readable
loading and existing all/maneuver/task2/custom selection to a concise frozen-input
import and one orchestration call. Keep native execution disabled during validation.
The replay cache has offline_build.mat, ocp.json and three wrapper MEX files; no
AcadosOcpSolver handle exists in the base workspace. Cache presence/dimensions do
not establish a match to the capture or current source fingerprint.

1. Add a complete-input adapter when returned prediction horizons are unavailable;
   preserve the legacy decoded-horizon branch, existing initialization semantics,
   recorded bounds and diagnostic outputs. Unknown returned X/U stay NaN.
2. Preserve original sample indices and explicit configuration provenance.
3. Wire the runner through reusable selection/import/factory calls. Factory reuse
   may instantiate only when execution is explicitly enabled. A new opt-in build
   guard must stop before generating/rebuilding if no matching cache exists.
4. Add comments for maneuver (3+4) and task2 ranges, allow custom stopping bounds.
5. Validate with synthetic inputs and the already cached preparedOne recording;
   no new folder scan, solver construction, build, solve, result or plot production.
Record results and limitations here; preserve the current five-state baseline.

### Readable cap-study wiring validation
Completed runCapStudyFromReadable and the variables-plus-one-call runner using
existing selectTimeRange, canonical import and create_solver. Four synthetic import
tests passed: input-only data with missing returned outputs, missing-grid rejection,
exact native clock mismatch rejection at 0.1 ms, and the existing decoded-output
branch. A fifth focused test verifies the actual recorded shift is not inferred
from tick difference. Native cache inspection found online build metadata/JSON
and three MEX wrappers; no solver object in the base workspace.

A real-data dry import reused cached preparedOne (rec1_037_warm), imported all 256
maneuver samples, retained the two requested samples at original source indices
30/31, restored available incoming initialization and kept unknown returned X/U
as NaN. No solver factory, build, solve or output writer was invoked. The cached
configuration was used only for structural validation, not asserted to match the
capture. Dry execution remains the runner default; AllowBuild=false prevents an
unexpected rebuild when native execution is later explicitly enabled.

The first dry import detected floating representation differences introduced by
MATLAB duration round-trips (max 1.7763568394002505e-15 seconds). The corrected check
compares original native metadata clocks exactly; no rounding or timestamp tolerance
was introduced. The 0.1 ms mismatch test remains rejected.

User screenshot clarifies the predictions bus enters warm-start as xPlanPrev/uPlanPrev,
while xGuess/uGuess are its outputs. Native MAT inspection found xGuess 205 values,
uGuess 120 values; these match solverInputs.x_init/u_init and their clocks exactly.
Directly named xtraj/utraj were not identified in this MAT. The legacy decoder
expects older P/x_pred/u_pred/nextX/nextU names, so its flag alone was not evidence
that all trajectories were absent. The new importer reads actual problem inputs;
it does not silently relabel guesses as returned trajectories.

A separate logged shiftSteps signal was also found at warm-start and the parent
Subsystem (range 1-8 in this sample), despite jobTick-minus-prev being one. New
preparations expose RecordedShiftSteps exactly. The report now corrects the earlier
claim that no actual shift was logged; explaining its algorithm still requires
its source. Twelve affected files were analyzed; two pre-existing create_solver
notices remain. The new shift-helper style notice was corrected separately.

Next action belongs to the user: select the saved readable file, confirm the matching
capture config, choose maneuver/task2/custom (Stopping) and requested sample indices.
Only explicitly enable AllowSolverExecution when ready to run. No full suites,
folder re-inventory, native builds or scientific reproduction are authorized by
this implementation validation.

Current recording policy (2026-12-07): no special filename-based exclusions. Earlier recording inventories above are historical observations, not file-selection rules.
