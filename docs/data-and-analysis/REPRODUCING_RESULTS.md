# Reproduce the current implementation

This guide describes the 2026-12-06 refactor. Read the
[assignment requirements](../references/requirements.md) and
[retained baseline/deviations](../references/implementation-baseline-and-deviations.md).
Reproducing historical results is not assignment conformance, exact replay
certification, instrument certification, or target real-time compliance.

## Start and locate data

From the source checkout in MATLAB R2026a:

```matlab
startup_project
dataRoot = ecu.io.dataRoot();
inventory = inventoryResults();
disp(inventory(:,["File","Kind"]))
```

`startup_project` only adds maintained code/model folders. It can be rerun after
new subfolders are added. Packages are resolved through their parent. Generated
builds, data, archives and vendor trees are excluded. Project-open
`scripts/project_startup.m` retains historical workspace/model initialization;
use the root bootstrap for offline reproduction without that initialization.

Default storage is `data/`. Optional `data_root` in the existing machine/account
local JSON profile selects one absolute or checkout-relative root; copy/migrate
the existing data tree there before changing this setting. `external_results_root`
no longer controls maintained experiment defaults. Dependencies and generated
solver builds remain code/build artifacts outside the scientific-data tree.

Historical recordings, reference results and labels are preserved beneath
`data/legacy/results`. Scenarios are in `data/shared/scenarios`. Old `results/`
and `scenarios/` junctions support saved paths/model callbacks; new code resolves
the physical data tree. These junctions are local compatibility aids and are not
required by the new S3b reproduction API. Raw data is not included in Git: obtain
the preserved data tree and local dependencies when reproducing on another PC.

## S3b: reproduce all currently saved VEOS labels

This reads saved warm/cold references, makes no solver calls, and creates the recording-named output for each study. It includes all recording folders found, with no hard-coded
30:40 or 41:42 restriction.

```matlab
studies = [fullfile(dataRoot,"legacy","results","VEOS","S3B"); ...
           fullfile(dataRoot,"legacy","results","VEOS","a6","S3B")];
for study = studies.'
    runS3b(Mode="reproduce", StudyFolder=study);
end
```

Each output has `manifest.json`, `processed/labels/rec1_*/*.mat`, and
`tables/label-batch-summary.csv`. Failed processing remains visible in tables;
an unresolved reference remains a valid unresolved label. The numerical
`make_labels`, reference routing, scales, thresholds and iteration accounting
are retained. No S3b certificate is inferred from a successful label export.

## S3b: run new VEOS multi-record analysis

Choose readable recordings from the inventory. Their `recordMetadata.SourceFile`
is resolved to the original immutable raw recording. `ecu.io.resolveInput` maps
an unavailable historical results/scenarios suffix into the configured data tree
after relocation; it never guesses by basename. Native execution requires local
acados/CasADi/compiler configuration and matching *existing* offline solver caches
under `%LOCALAPPDATA%/ECUControl/offline`. It never builds these caches implicitly.
The VEOS build manifest must correspond to the recording. A missing manifest
still permits the historical diagnostic controller-config fallback with a warning;
this is explicitly unverified build provenance.

```matlab
files = [fullfile(dataRoot,"legacy","results","VEOS","a6","rec1_041_warm_readable.mat"); ...
         fullfile(dataRoot,"legacy","results","VEOS","a6","rec1_042_cold_readable.mat")];
run = runS3b(Mode="execute", ReadableFiles=files, AllSamples=true, ...
    TimeWindow=[-Inf Inf], CompareProject=true, RobustQp=true);
```

`AllSamples=false` retains the diagnostic nonzero-status selection; replay then
retains the original status-2/status-4 filter. `TimeWindow` is always explicit
and applies independently of AllSamples. Start with a bounded window when debugging.
Native solver work is serial. All stages share one study directory inside the new
run; they never select an unrelated `S3B` or `all_samples` tree implicitly.

The cascade, also callable one stage at a time for development, is:

1. `step01_prepare_veos_samples(files, studyFolder, ...)`
2. `step02_replay_veos_samples(studyFolder, ...)`
3. `step03_reference_veos_samples(studyFolder, ...)`
4. `step05_compare_veos_reference_project(studyFolder, ...)` (optional)
5. `step06_test_veos_robust_qp(studyFolder, ...)` (optional, requires PROJECT)
6. `run_veos_sample_labels(studyFolder, newOutputFolder, ...)`
7. `plot_veos_replay_samples(replayFile, solveIndices)` or
   `plot_veos_reference_residuals(referenceFile, newFigureFolder, ...)`.

Use a newly allocated `ecu.io.runDirectory("S3b","study-name")` for manual stages.
Repeating an analysis replaces its recording-specific derived folder. Raw inputs are protected. PROJECT/ROBUST reuse the saved online
estimate, and compiled solver instances are reused within each reference batch.
Tables are concatenated once per batch instead of repeatedly growing.

Duplicate single-MAT reference study scripts are preserved in the source archive
and superseded by these VEOS-named multi-record functions. SCALEXIO adapters and
generic replay kernels remain because their input contracts differ.

## S3a and subsequent assignment blocks

```matlab
runs = inventory(inventory.Kind == "closed-loop-run",:);
for file = runs.File.'
    runS3a(RunFile=file);
end
```

`runS3a` reproduces the existing four figure groups from a saved closed-loop run.
Historical execution entry points remain in `experiments/week02`; opening the
MATLAB project, local toolchain setup and the selected controller build are
prerequisites for new simulation. Dirty models are never saved by reproduction.

`runS4`, `runS5`, `runS6`, `runS7`, `runS8a`, and `runS8b` currently write explicit
**not_implemented** capability reports plus a data inventory. They are discoverable
entry points, not completed research implementations. They do not simulate,
deploy to hardware, fabricate tables, or certify historical data. Implement each
block against its requirements in a later scoped plan.

## Checks and provenance

Run `test_offline_analysis(char(ecu.project.root()))` for existing mock/import tests.
`test_refactor(root, referenceFile)` checks storage/path boundaries and exact
label/history equality against a saved reference. `test_veos_batch(root, study,
newTemporaryFolder)` exercises two diagnostic events using existing native caches;
it is an integration check, not a full campaign or performance certificate.

See [the dated execution plan](../../refactor/refactor_2026-12-06.md),
`refactor/preservation.json`, `refactor/data-migration.json`, and
`refactor/validation.json` for actual evidence and limitations. Original branches,
index/worktree patches, source archive and repository bundle are outside the
checkout in the sibling preservation directory recorded there.

Developer adapters now take explicit inputs: `run_convert_veo_readable(inputFiles)`,
`plot_veos_results(ReadableFile=file)`, `run_decode_scalexio_profiler(nativeFile)` and
`run_plot_scalexio_profiler(decodedMatFile)`. Their new outputs use separate central
S3b bundles; no base-workspace `profile` variable or recording overwrite is required.
Explicit low-level output arguments remain available for composition/tests; public
runners own the central-root constraint. Documentary CSV snapshots and third-party
ASM fixtures are documentation/vendor assets, not new scientific run storage.

The seven previously tracked scenario baseline/metadata files and historical
results README are tracked at their central `data/shared/scenarios` and
`data/legacy/results` paths. This retains the existing small baseline fixtures
on clone; the remaining large datasets stay excluded from Git. Historical Week 2
comparison figures/tables are preserved under `data/legacy/experiments` with an
old-path compatibility junction. Validation artifacts are under
`data/S3b/refactor-validation/2026-12-06`; see the migration/validation manifests.

## Follow-up code consolidation
Recording converters and their run adapters live in scripts/recordings; profiler,
prediction and recording-analysis runners live in scripts/analysis. Existing
function names are unchanged. Run startup_project after updating the checkout.
File checksums share ecu.io.fileSha256; old logging/simulation APIs delegate to it.
See refactor/code-usage-audit-2026-12-06.json for retained zero-caller candidates
and the confirmed scratch removals. Do not delete a file merely for lacking a
text caller: models, tools and external users may invoke public APIs dynamically.

## Superseding user direction: recording names (2026-12-06)
Derived output uses recording names/numbers, not UUIDs, timestamps or numbered
versions. Repeating the same analysis replaces its previous derived output.
Raw input recordings remain untouched. This supersedes earlier instructions
requiring unique/immutable derived run folders. Multi-record batches list their
input files in the manifest and use first/last recording names plus count.

Current output contract: recording-based names; repeated derived analyses overwrite their own outputs. Raw inputs and other recording/analysis folders are preserved. Historical evidence may describe the superseded versioned policy.

## Code-only maintenance checks
Run runtests(fullfile(ecu.project.root(),"tests","offline_analysis","testOutputContract.m"))
for synthetic overwrite, naming, raw-input protection and lock checks. These use
temporary text/JSON only. Existing reference/import tests are optional integration
checks; do not rerun them or reproduce MAT/plot results for routine code cleanup.
