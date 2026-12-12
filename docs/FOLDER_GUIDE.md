# Source and data folder guide

Current structure after the 2026-12-06 refactor:

```text
startup_project.m                 Safe path-only bootstrap
AGENTS.md / ARCHITECTURE.md        Working rules and system boundaries
src/+ecu/                         Reusable domain and infrastructure functions
  +project/                       Checkout identity and maintained path discovery
  +io/                            Sole data-root resolver, unique bundles, guards
  +offline_analysis/              Replay/reference/label kernels and data adapters
workflows/                        Public runS3a/runS3b/runS4...runS8b entry points
  offline_analysis/reference_study/ VEOS-named multi-record development stages
experiments/                      Existing study protocols and execution drivers
scripts/                          Build/setup/integration and development adapters
config/                           Shared controller/scenario config; ignored local profiles
models/                           Maintained Simulink models
tests/                            Contract and regression checks
docs/                             Requirements, baseline register and technical guides
refactor/                         Dated refactor plan, preservation/migration/validation evidence
data/                             Single scientific-data root (ignored by Git)
  shared/scenarios/               Preserved shared scenario datasets
  legacy/results/                 Immutable historical recordings/results; original hierarchy
  legacy/scripts/                 Preserved loose development MAT evidence
  S3a/ ... S8b/                   New assignment-block experiment/run-id bundles
build*/ integrations/ dependencies/ Generated code and external tooling; not scientific results
```

Each new run has raw/processed/tables/figures/reports/logs and provenance metadata.
Simulation runners retain their established data/metadata contract inside recording-specific
directories; they are not rewritten into a second numerical pipeline. Generated
solver MAT build records are build artifacts, distinct from scientific recordings.

`results/` and `scenarios/` are narrow local compatibility junctions, not second
storage locations. Never recursively add either to MATLAB's path. Raw/old run
files are immutable; derived analyses get a new run directory. New subfolders in
maintained code roots are discovered on the next startup; adding a new top-level
code root requires updating setupPaths explicitly.

Start with [REPRODUCING_RESULTS.md](data-and-analysis/REPRODUCING_RESULTS.md). Requirements and the
dated baseline/deviations register jointly govern changes. Planning follows
[PLANS.md](PLANS.md); the active refactor record is
[refactor_2026-12-06.md](../refactor/refactor_2026-12-06.md).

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

## Results alias removed — 2026-12-06
The root results/ compatibility junction was removed at the user's request. Historical results exist only at data/legacy/results. Use ecu.io.legacyResults() for historical reads; do not recreate the alias. No data files were deleted.


Current output contract: recording-based names; repeated derived analyses overwrite their own outputs. Raw inputs and other recording/analysis folders are preserved. Historical evidence may describe the superseded versioned policy.

## Individual S3b objectives

See [scripts/s3b](../scripts/s3b/README.md) for variables-plus-one-call entry
scripts, grouped by preparation, offline tools, nine failure tests, checks 01-13,
reporting and separate plotting. Reusable functions are in src/+ecu/+s3b; existing
ecu.offline_analysis remains the numerical calculation layer. Derived outputs use
only dataRoot/S3b/analysis/<recording-or-campaign>/..., with per-objective overwrite.
No new raw recording copies, generated result campaigns or path aliases are needed.
