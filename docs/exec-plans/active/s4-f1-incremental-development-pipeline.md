# S4 Family 1 incremental development pipeline

## Purpose and authorization

Retain compatible completed work, identify pending or incompatible stages at
sample level, process only explicitly pending jobs, then rebuild combined tables
from the full retained saved collection. The first implementation deliverable is
a read-only inventory/work report. This document is a plan, not authorization to
run solvers, rebuild caches, regenerate recordings, or replace existing results.
Current authorization: implement all milestones in code. Do not execute studies or regenerate real data; follow the validation limits below.

Preserve the five-state/N40 baseline, existing S3b calculations, cold/warm
initialization and approved reference/fallback behavior. No numerical DEV/GAP
correction is part of this orchestration change. Relevant authority: A7 splits
and first-batch/expansion cohorts, S4 dataset sampling, A8 row schemas and current
baseline/deviations. Preserve the existing sample-map convention: k is the
recorded resultJobTick, not a row number, rounded timestamp or k+1 conversion.

## Inspected current constraints

- scripts/s4/analysis/preparation/run_s4_prepare_selected_records.m defaults to
  training instances 1:5 and five samples per recording in a time window.
- ecu.s4.analysis.listRecordings explicitly filters Split="training" and
  requires exactly one matching acquisition for each requested instance/mode.
- ecu.s4.analysis.prepareSelections writes selected_recordings.csv, sample and
  summary tables, and per-record selection files; it does not merge expansions.
- ecu.s4.analysis.requireSelections enforces the ten-recording/fifty-job pilot.
  readReferenceProfile calls it before validating comparison/fallback snapshots.
  Appending rows directly to that cohort would invalidate its frozen decisions.
- ecu.s4.preparation.directSampleMap already maps genuine valid resultJobTick
  and resultRunId to original native record indices. selectSamples already
  selects exactly 1:8:153. Reuse both without substituting nearby rows.
- Dataset assembly already supports compatible per-record reuse, but that is
  not sample-level stage resumability. It must not become a second solver path.
- There are separate pilot-analysis and full prepared-dataset study paths.
  Inventory both; preserve their provenance and reuse only after matching inputs
  and settings. Never assume their artifact layouts or reference choices match.


## Mandatory validation limits ? owner direction

- Default implementation validation is changed-file static analysis plus small,
  temporary synthetic fixtures. Test only changed code and affected dependencies.
- Do not validate implementation by running the pipeline on actual recordings,
  loading full MAT solver/iteration histories, rebuilding combined datasets,
  running solvers, creating solver builds, regenerating results or producing plots.
  These need an explicit user request for that specific real-data activity.
- Inventory defaults to filenames/CSV metadata only. Deep payload inspection is
  an explicit opt-in for the user, never an automatic follow-up or a prerequisite
  invented during routine code work. Do not run even the live metadata inventory
  merely to demonstrate implementation when synthetic fixtures cover the change.
- File presence does not prove compatibility. Missing provenance/settings means
  unverified, with a precise reason; it does not authorize expensive verification
  or recomputation. Completed numerical failures/unresolved outcomes remain saved.
- Keep output short. Reuse passed checks; repeat only affected checks after an
  actual relevant edit or failure. Do not broaden a failed check into environment
  repair, GUI troubleshooting, new verification frameworks or repeated retries.
- A long verification read is not grounds to restart it or launch parallel work
  in the MATLAB session. Stop the unnecessary approach safely; preserve user
  models/session state and report any unfinished validation honestly.
- Minimal MCP connectivity checks remain required by AGENTS.md. Reuse a successful
  connection in the unchanged session; do not repeatedly probe it.

## Intended identities and states

Acquisition key: Family, Split, Instance, source warm/cold mode, exact Recording,
attempt/run identity and native source file. Repeated acquisition attempts are
distinct evidence; multiple candidates need an explicit acquisition manifest
choice. Never pick the newest or best outcome automatically.

Launch key: acquisition key + ResultRunId + JobTick, retaining SourceRecordIndex,
native timestamp and frozen input provenance. Index is a locator, not sufficient
identity by itself. Solver trial key adds SolverStart, settings/build identity,
cap, profile/route and stage-specific options. Warm-source data and replay start
are different fields: one recording may be replayed with both starts.

Labels use launch key + SolverStart + approved reference provenance. Descriptors
use one row per launch and their history/scene/configuration settings. They also
depend on relevant full recording history, not just the selected current row.

Stage states:

| State | Meaning | Planned action |
| --- | --- | --- |
| ready | Completed artifact with verified compatible identity/inputs/settings | Reuse |
| missing | Required artifact/job is absent | Queue when dependencies are ready |
| interrupted | No validated completed artifact was published | Resume unfinished job |
| error | Execution/loading failed; retained diagnostic explains why | Report as pending; retry only under an explicit execution policy |
| stale | Source inputs, settings or required dependencies changed | Report; preserve artifact and require an explicit rebuild decision |
| unverified | Legacy artifact lacks enough evidence for compatibility | Report; do not claim ready or silently rerun |
| blocked | Missing dependency, ambiguous acquisition or unresolved decision | Report the precise blocker |

A valid completed solve with unresolved/loose reference, a censored label, or a
failed scientific check is not an interrupted computation. Retain its numerical
outcome. Do not rerun it merely to obtain a different outcome or an exact label.
Missing status and a legitimate saved failure status must remain distinguishable.

## Milestone 1: read-only work inventory (first implementation deliverable)

1. Inspect explicit acquisition/run manifests and source folders under
   data/S4/F1/MeasurementData/training and calibration. Include existing readable,
   pilot selection, prepared_dataset, analysis, studies and reference/fallback
   artifacts. Use manifests and targeted file reads; avoid global metadata dumps.
2. Report first-batch expected coverage for training 1:20 and calibration
   151:160, warm and cold. Also inventory collected expansion IDs (training
   21:150, calibration 161:200), annotating the A7 expansion round. Do not queue
   uncollected recordings as if inputs existed. Exclude evaluation 201:220 and
   reserved IDs. Family 1 scope never establishes four-family completion.
3. For each declared/acquired launch, inspect required stage identities and
   dependencies. Use recorded identities and existing frozen provenance. File
   bytes/mtime may detect a change cheaply but do not establish compatibility.
   Targeted content verification may be needed for legacy evidence; absence of
   proof is unverified, not ready. Do not invent a new opaque cache identity.
4. Return a worklist table containing Family, Split, Instance, Recording,
   source mode/attempt, run ID, job tick/k, source row, sampling policy, replay
   start, reference profile/route, per-stage states, Reason, NextAction and
   supporting artifact paths. Include a per-record coverage summary, acquisition
   ambiguities, and required job-tick gaps. A launch/start may need separate rows.
5. Proposed runner: scripts/s4/analysis/preparation/run_s4_inventory_work.m;
   one reusable ecu.s4.analysis.inventoryWork objective. Variables/options at
   the top, one function call. Return tables in memory by default. Optional
   report-only export goes under analysis/<campaign>/incremental_inventory with
   a README map; it never rewrites selections, manifests, choice files or data.

Example display (the actual report will include the full keys):

| Recording/sample | Readable | Replay | Reference | Labels | Descriptors | Next action |
| --- | --- | --- | --- | --- | --- | --- |
| Compatible completed launch/start | ready | ready | ready | ready | ready | skip |
| Compatible launch missing descriptor | ready | ready | ready | ready | missing | descriptors only |
| New acquired recording | missing | blocked | blocked | blocked | blocked | prepare readable |
| Changed frozen input | ready | stale | blocked | blocked | blocked | review stale input |

Acceptance: every reported ready job has inspectable compatibility evidence;
ambiguous/missing acquisitions and stale jobs have reasons; no solver or scientific
artifact is constructed. This milestone does not execute pending jobs.

## Milestone 2: additive official selection, preserving the pilot

1. Generalize discovery to an explicit pair of training/calibration folders and
   requested cohort IDs. Reuse findMeasurementRecordings/readable preparation.
   Keep existing pilot entry behavior available, rather than silently changing
   the meaning of its parameters or overwriting pilot outputs.
2. Preserve pilot selection artifacts and their reference-decision snapshots.
   Introduce a separate official cohort manifest/selection namespace alongside
   existing per-record files. Name it by purpose, not UUID or timestamp. Maintain
   membership separately from the physical launch identity, so the same launch
   can be both pilot and official without duplicate computation or duplicate fits.
3. Use directSampleMap and selectSamples for official k=1,9,...,153 within the
   documented eligible run window. Never fabricate a missing launch from a nearby
   native row. Keep internal missing ticks explicit. Treat ticks after a verified
   early end as not expected; if the end cannot be verified, report uncertainty
   rather than claiming coverage. Do not infer an early end from the last valid
   solver result alone.
4. Merge cohort membership and summaries by stable acquisition/launch keys.
   A second preparation pass is idempotent. Compatible overlapping pilot samples
   are reused; nonoverlapping pilot launches remain supplementary evidence.
   Required sampler-policy membership must be explicit in exported identity maps.

## Milestone 3: compatibility-aware pending-job execution

1. Add pending-job filters to existing replay/reference/label/descriptor runners
   and underlying batch orchestration. Reuse their existing calculation functions,
   solver setup and progress/summary reporting. Do not create duplicate numerical
   implementations. Keep native solver execution serial and opt-in; building is
   independently disabled by default.
2. Before a job runs, recheck its inventory dependencies to avoid acting on a
   stale worklist. Skip validated completed jobs; resume only missing/incomplete
   jobs. Keep unrelated rows in the same saved per-record result untouched.
3. Persist completion at the smallest existing recoverable job boundary, then
   validate before marking ready. Temporary/in-progress writes do not count as
   completed evidence. On interruption, the next inventory queues only remaining
   or uncommitted work. Retain error messages and avoid automatic retry loops.
4. Extend provenance from frozen inputs, run/job identity, source row, source
   configuration and stage settings. Include solver start, cap and reference
   profile/route; descriptor reuse also verifies previous usable solve/history,
   current scene, launch state and its activity-source policy. Do not silently
   equate older proxy descriptors with current returned-output descriptors.

Dependency sequence:

    readable -> official selection -> replay -> reference -> labels
                                            current/history inputs -> descriptors
                       complete compatible saved collection -> combined bundle

Descriptions clarify dependencies: descriptors need their actual implementation
inputs and full history; they do not need labels merely because they appear later
in a convenience runner sequence. Report shared solver work only once per trial.

## Milestone 4: reference route and cohort provenance

Keep the existing pilot comparison and fallback decision bound to their original
cohort, source snapshots and settings. Separate validating that frozen decision
from enforcing a fixed ten-recording cohort on every consumer. Do not mutate a
decision snapshot to make a larger manifest appear approved.

For the expanded official cohort, carry forward the owner's existing approved
route while recording the original decision artifact, its evaluated cohort and
the newly covered cohort. Extending the cohort does not require another approval
for an unchanged already-approved route. It also does not establish expanded-cohort
reference quality: report actual unresolved/loose/resolved outcomes separately.
If the recorded decision itself is missing or incompatible, report that blocker;
do not choose a replacement route. Any route change requires the owner's decision.
Keep MIRROR/PROJECT/fallback results distinct and reusable.

## Milestone 5: conflict-safe merges and combined outputs

1. Union compatible saved result collections, including retained pilot artifacts,
   through identity/provenance adapters. A matching duplicate is reused once.
   Conflicting values for the same complete key stop the affected merge with
   both paths and differing fields. Do not use last-writer-wins or concatenate
   duplicate rows into the fitting cohort. Reference revisions are separate
   provenances, not silent replacements of older labels.
2. Assemble official S4 rows for downstream fits; retain supplementary pilot
   membership/evidence separately and visibly. Training and calibration IDs never
   cross splits. Preserve legacy A8 table schemas with a separate identity map
   where extra keys/membership would otherwise alter a fixed schema.
3. Keep authoritative outputs at:

       data/S4/F1/dataset/dataset_v1.mat
       data/S4/F1/dataset/  (readiness and datacard)
       data/S4/F1/analysis/<campaign>/run_write_tables/
                           (combined tables and row identity map)

   Keep per-record artifacts as reusable sources. Complete saved collection means
   all retained eligible evidence, not only jobs produced in the latest invocation.
4. Build the candidate bundle and exports in a separate staging directory. Check
   keys, schema, row counts, split separation and retention before publication.
   Verify every previous retained identity/value remains available unchanged;
   represent newly official/supplementary membership explicitly rather than
   silently dropping old pilot rows from historical evidence.
5. Publish the validated bundle with a recovery copy and a publication manifest.
   MATLAB MAT files, CSVs and datacards across two directories are not one atomic
   filesystem transaction. Use a commit marker/checkpoint and rollback on partial
   failure, retaining the previous usable bundle until publication completes.
   Use recording/campaign purpose-based paths, never UUID output names. Recovery
   copies are temporary transaction safeguards, not a permanent result-version
   scheme. Do not delete user raw data or unrelated outputs.

## Milestone 6: focused synthetic validation before any studies

- Ready jobs are skipped; numerical unresolved results remain completed outcomes.
- Missing/interrupted jobs are queued; stale/unverified/error jobs are explained.
- Missing acquisition and multiple attempts never choose a silent replacement.
- Training/calibration remain distinct; evaluation is excluded.
- Exact required k mapping, internal gaps and verified short runs are distinguished.
- Preparing twice preserves selections and adds no duplicate membership/launches.
- Pilot/official overlap reuses compatible evidence while retaining policy identity.
- Partial-result merge preserves prior rows; conflicts stop with actionable keys.
- Changed config/start/route/history invalidates only affected dependent jobs.
- Expanded-cohort work does not rewrite the pilot route decision or its snapshot.
- Interrupted publication preserves/recoverably restores the old combined bundle.
- Changed MATLAB files pass Code Analyzer and changed-path formatting checks.

Use tiny synthetic fixtures with cleanup, no solvers, real acquisition conversion,
dataset rebuilding, result reproduction or figure production during implementation.
Do not rerun unchanged passed tests or launch broad controller regressions.

## Progress

- Read-only source/requirements inspection completed for this planning request.
- Training-only filtering, destructive summary writes, fixed pilot cohort gates,
  direct job-tick mapping and assembly reuse boundaries confirmed from source.
- Read-only inventory implemented. Default mode reads filenames/CSV metadata;
  full MAT payload inspection is explicit opt-in. Seven synthetic inventory tests passed.
- Incremental preparation, stage checkpoints/resumption, conflict-safe merge,
  saved-only assembly, publication rollback and runner wiring implemented in code.
  These paths still require the focused integration review listed below.
- Eight incremental synthetic tests passed across scoped runs. The initial two
  checkpoint failures were fixed; only those two tests were rerun and both passed.
- The checkpoint fix uses .pending.mat and header-only write validation, avoiding
  a full reread of solver histories. No solver or real-data regeneration ran.
- A live deep inventory attempt was interrupted by the owner after unnecessarily
  loading large saved histories. The actual pending-work report remains unfinished.
  Do not repeat this read as implementation validation.
- Full-pipeline completion is NOT claimed. No commit or push performed.

## Discoveries and decisions

Sample identity and sampler membership are separate. Reference quality is a saved
scientific outcome, not an execution-completion flag. Recording source mode and
solver initialization mode are separate. Full-history descriptor dependencies and
reference-choice snapshots must be part of reuse decisions. The read-only inventory
must work even when pilot approval gates would reject an expanded cohort.

## Outcomes, recovery and next action

Current status: implementation substantially written; integration review incomplete.
Existing scientific measurements, selections, solver caches and result bundles
were not regenerated or replaced during this work.

Remaining tasks, in priority order:

1. Finish legacy descriptor reuse and provenance guards. Compatible overlapping
   pilot evidence must be reused; unverified legacy rows must not be silently
   recomputed or overwritten.
2. Review runner wiring and combined-output retention/publication. Confirm official
   and supplementary memberships remain separate, dependencies are correctly bound,
   and prior rows/history survive updates. Inspect source only; use small synthetic
   fixtures only if a specific gap or code change requires them.
3. Run changed-file static analysis and scoped formatting checks. Static checks for
   the full incremental implementation have not yet been completed.
4. Record final findings and remaining limitations here and in the inventory guide.
   Keep this plan active until these items are resolved.

Do not rerun the eight passed incremental tests without a relevant change or new
failure. No full pipeline run, actual-recording verification, solver execution,
cache build, result reproduction or plots are authorized as routine validation.
The owner will run preparation and studies later. Recovery remains limited to this
work's scoped code/doc changes; preserve all existing data and unrelated edits.
