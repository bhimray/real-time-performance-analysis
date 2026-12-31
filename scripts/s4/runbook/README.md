> The [maintained S4 workflow](../README.md) supersedes the subset orchestration
> described below. Use prepared_dataset.mat for selections, run_s4_descriptors for
> saved features, and run_assemble_dataset for joining saved artifacts.

# S4 Family 1: complete study runbook

[S4 map](../README.md) · [Incremental implementation plan](../../../docs/exec-plans/active/s4-f1-incremental-development-pipeline.md) · [Recording contract](../RECORDING_CONTRACT.md)

## Current readiness

This is the run order and a map of the inputs, settings and outputs. It is not a
claim that the complete pipeline has been commissioned. Eight incremental synthetic
tests passed across scoped runs. Legacy descriptor reuse/provenance guards, final
runner/publication integration review and full changed-file static checks remain
unfinished. Do not launch the complete unattended campaign yet.

The state-sweep scripts still use legacy trial discovery and a fixed MIRROR profile;
their compatibility with the new per-stage checkpoints and approved fallback route
must be resolved before the sweep. Gate A also needs explicitly configured measured
inputs and target commissioning. These are not automatic consequences of running
the dataset scripts.

Implementation verification stays limited to source/static checks and small
synthetic fixtures. Do not use full recording histories, solver campaigns or result
regeneration to validate these code changes.

## What you are running

There are three different activities:

1. **SCALEXIO acquisition:** execute a scenario and record its raw measurements.
2. **Offline studies:** replay frozen logged problems and create references, labels
   and descriptors. The offline replay does not rerun the vehicle scenario.
3. **S4 analysis and target experiments:** process the saved dataset, fit models,
   run state perturbations, and prepare/measure Gate A.

If your required SCALEXIO recordings already exist, start with preparation below.
Recollect only where required acquisitions or channels are missing.

## Folder map

```text
data/S4/F1/
├── MeasurementData/
│   ├── training/                         original warm/cold MAT acquisitions
│   └── calibration/                      original warm/cold MAT acquisitions
├── isolated_runs/                        acquisition/build/scenario metadata
├── dataset/
│   ├── instances/                        saved scenario definitions/metadata
│   ├── readable/                         complete readable recordings + summaries
│   ├── recordings.csv                    explicitly declared acquisition identities
│   ├── recorded_solver_config.mat        confirmed recorded configuration
│   ├── prepared_dataset.mat              official frozen samples and full history
│   ├── dataset_v1.mat                    assembled saved study collection
│   └── readiness/datacard outputs
├── studies/<recording>/
│   ├── online/sample_<job>/              shared warm/cold replay checkpoints
│   ├── <reference profile>/              reference/label checkpoints
│   │   └── <fallback route>/             present for non-baseline routes
│   └── descriptors/sample_<job>/          one descriptor checkpoint per launch
├── analysis/
│   ├── <pilot recording>/                original pilot evidence; retained
│   ├── reference_comparison/             original route decision provenance
│   ├── fallback/                         retained fallback results/decision
│   └── official_development/
│       └── run_write_tables/             combined CSV tables and identity maps
├── processing/                           v1 processing; timing/ is separate
├── rate_fits/                            saved rate-fit outputs
├── state_dependence/                     H-T/H-F outputs
└── state_sweep/                          sweep selection/results when commissioned
```

Use `ecu.io.dataRoot()`; do not substitute a second results directory. Raw inputs
and the original pilot remain protected. New stage checkpoints do not authorize
replacing stale or conflicting existing evidence.

## 0. Open the correct checkout

Open MATLAB in the active project, then:

```matlab
startup_project
projectRoot = ecu.project.root();
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
```

The commands below use paths relative to the project root so similarly named pilot
and official entry scripts are not confused. `run(fullfile(projectRoot,...))` can
be used instead of entering a script's short name.

Example:

```matlab
run(fullfile(projectRoot, "scripts", "s4", "preparation", "run_prepare_dataset.m"))
```

## 1. Confirm the cohort and acquisition choices

| Cohort | Training IDs | Calibration IDs |
| --- | --- | --- |
| First batch, F1 | 1–20 | 151–160 |
| Collected development expansion | 21–150 | 161–200 |
| Excluded from development processing | Evaluation 201–220 | Reserved 221–300 |

Keep training/calibration separate even when both are processed in one batch.
Instance ID identifies the scenario. Recording name also identifies source start,
run and acquisition attempt. A warm recording can later be replayed from both warm
and cold initializations; those are separate solver trials of the same launch.

For repeated acquisition attempts, declare the intended recording in
`dataset/recordings.csv`. Do not choose by newest timestamp or best solver outcome.
Retain the other attempts as evidence. Missing acquisitions remain missing.

Run `analysis/preparation/run_s4_inventory_work.m` with:

```matlab
inspectPayloads = false;
outputFolder = "";
```

This reads filenames and CSV metadata, not full MAT histories. The returned
`pendingWork` contains `FirstBatchCoverage`, `Acquisitions`, `Worklist`, `Summary`,
`ArtifactRegistry` and `Issues`. Presence remains `unverified`; it is not a reuse
certificate. Deep inspection is explicit opt-in and is not part of routine setup.

**Stop here if:** acquisition attempts are ambiguous or metadata identifies the
wrong instance, split, build or configuration.

## 2. Prepare missing readable recordings

Runner: `preparation/run_prepare_acquisitions.m`.

Check the top variables:

- `recordingFolder`: `MeasurementData`, covering both splits recursively.
- `sourceLayout="measurement_data"`.
- `outputFolder`: `dataset/readable`.
- `controllerDevice`: must match the recorded device; current runner uses Platform_3.

Run the script. It preserves the complete acquisition; this is not a cropped
analysis dataset. Maneuver Running=3 and Stopping=4 define later selection windows.

Inspect `readable_preparation_summary.csv` and `readable_pending_summary.csv`.
The first retains the saved collection; the second exposes the latest preparation
attempt's states. Existing files without sufficient source provenance are retained
as unverified, rather than silently overwritten.

**Proceed when:** the intended recordings have usable readable evidence and any
stale/unverified provenance issues have been resolved explicitly. A MAT filename
alone does not establish successful preparation.

## 3. Prepare the official exact-k samples

Runner: `preparation/run_prepare_dataset.m`.

Confirm `configFile` matches the recorded controller and the archived
`recorded_solver_config.mat`. This file describes the recorded problem; it does
not mean an offline solver must have run on SCALEXIO.

The official rule is:

```matlab
k = 1:8:153;
```

`k` is the recorded result job tick. It is not a row counter or SQP iteration.
Missing ticks are not replaced by nearby rows. A verified short run can have fewer
eligible samples; the last successful solve alone does not prove the run ended.

This prepares/merges `recordings.csv` and `prepared_dataset.mat`, retaining existing
official selections. Read `prepared.IncrementalReadiness` and `prepared.Issues`.
Legacy selections lacking source-version evidence remain saved and unverified.

The five-sample time-window pilot stays separate. The alternative entry
The former duplicate subset preparation entry has been removed. Use the
preparation runner above as the standard full-dataset path.

## 4. Run the missing offline study stages

For the first expanded cohort, run individually in this order:

| Order | Runner under `analysis/offline_tools/` | Purpose |
| --- | --- | --- |
| 1 | `run_s4_online_replay.m` | Reproduce each frozen launch with the online profile |
| 2 | `run_s4_reference.m` | Obtain reference solutions using the approved profile/route |
| 3 | `run_s4_labels.m` | Create labels from matching warm/cold reference pairs |
| 4 | `run_s4_descriptors.m` | Describe the launch using scene, state and full prior history |

Their official branch uses `useOfficialDataset=true`. Running these entry scripts
explicitly permits their requested pending work. `allowBuild=false` prevents an
unexpected solver rebuild. If a matching compiled cache is absent, stop and resolve
that build deliberately; do not toggle build permission merely to suppress an error.

Compatible completed checkpoints are skipped. Missing/interrupted stages are the
pending work. Unverified/stale existing evidence is retained and reported. A saved
reference with status `unresolved` or `ref_loose` is a completed numerical outcome,
not an instruction to repeat the solve until it converges.

`legacyOptions` supplies exact approved `Replay`/`Reference` solver-options structs
when adopting old results. Do not invent these options or use another profile's
settings. Missing proof can block legacy reuse. Legacy descriptor integration is
one of the remaining readiness items stated at the top of this guide.

After the first controlled stage sequence, the combined resume entry is:

```matlab
run_studies
```

It exposes `stages`, `pendingJobs`, `legacyOptions`, `allowExecution` and `allowBuild`.
Do not run both the individual sequence and combined runner for the same invocation.

For an explicit pending subset, the schema is:

```matlab
pendingJobs = table( ...
    "<exact recording name>", ...
    9, ...
    "warm", ...
    "reference", ...
    VariableNames={'Recording','JobTick','SolverStart','Stage'});
```

Use real saved identities. Label work is paired and descriptors are launch-level;
do not duplicate them once per replay start. An empty pending table means consider
all official selected launches, with completed compatible stages skipped.

The approved route is read with its original decision provenance. Expanding the
cohort does not rerun the MIRROR/PROJECT/fallback decision or prove its quality on
new samples. Report the new outcomes. A route change requires a separate decision.

## 5. Assemble the saved collection and publish tables

Runner: `preparation/run_assemble_dataset.m`.

Inputs are saved stage checkpoints and explicit run evidence. Assembly must not
solve problems or silently compute missing descriptors. Missing/stale stage inputs
stop the affected assembly and leave the previous combined bundle available.

Outputs remain:

- `dataset/dataset_v1.mat`, readiness and datacard.
- `analysis/official_development/run_write_tables/`: label/descriptor tables,
  `labels_row_identity.csv` and `cohort_membership.csv`.

Official rows feed the subsequent fits. Pilot tables/history remain supplementary.
Shared physical launches can have both memberships without duplicate fitting rows.
Conflicting values for the same stable key stop the merge.

Publication stages candidate outputs and uses recovery copies across the dataset
and analysis folders. The bundle is committed last. A failed transaction retains
recovery information; do not delete an unresolved recovery directory or force a
second publication over it. Review it before using the explicit recovery helper.

The former duplicate subset assembly entry has been removed; the standard
full-dataset entry is the preparation runner above. `run_s4_write_tables` can later
re-export a saved official bundle without solving or relabeling.

## 6. Process labels and inspect data readiness

Run `processing/v1_process.m`.

It reads `dataset_v1.mat` and writes processing summaries under `processing/`.
Inspect exact/lower-bound/unresolved label counts, initial-iterate hits, branch and
reference-status distributions. Keep all exclusions and unresolved outcomes visible.

Then use `plotting/run_plot_processing.m` for figures. Plotting is separate from
the solver studies. Full effort-over-time plots require full-recording effort
trace evidence attached to the dataset; the official labeled subset cannot stand
in for a full controller timeline. That trace handoff must be checked during the
remaining integration review. Missing run evidence remains unknown, not successful.

## 7. Rate fits and H-T/H-F

Run:

```matlab
rate_fits
htf_analyze
```

Both live under `processing/` and read the saved dataset. Outputs go to
`rate_fits/` and `state_dependence/` respectively. They are analysis steps: run
them deliberately after assembly, not as implementation tests.

Keep primary `l_needed` and secondary `l_needed_plus` results separate. H-T/H-F
eligibility needs the required exact labels, complete descriptor columns, declared
training/calibration splits and eligible instance folds. Five folds are based on
instances; do not randomly split neighboring samples from the same recording.
If readiness says calibration rows are zero or features are missing, report that
limitation and resolve the inputs. A saved plot does not establish eligibility.

## 8. A9.12 timing is a separate measurement workflow

See [the timing README](../../../data/S4/F1/processing/timing/README.md).

`run_calibrate_timing` first saves up to 500 distinct seeded development identities.
Actual calibration replays them at cap 10. Only usable calls with positive SQP
counts contribute to `c_ref = median(SolveDuration_s/Iterations)`.

`run_normalize_timing` computes dimensionless normalized durations and F1 P05/P50/P95.
Its default saved cap-10 replay distribution is not historical SCALEXIO timing.
Recorded SCALEXIO durations need actual matching target-machine/session calibration
and provenance. Never substitute `trace.Time_s` for `trace.SolveDuration_s`.

Do not create a new desktop reference and use it to normalize old target timings.

## 9. State sweep: commissioning gate

Intended order: `state_sweep/run_select_sweep.m`, then `run_state_sweep.m`.
The sweep creates new perturbed solves; it is not just saved-table processing.

Before running, resolve these inspected current-script dependencies:

- Selection calls `listTrials` with a fixed `reference_mirror` profile and legacy
  trial layout. Confirm/adapt it to the official checkpoints and approved route.
- The sweep uses `dataset/recording_config.mat`; verify the correct archived config
  path instead of assuming it matches `recorded_solver_config.mat`.
- The runner constructs solvers before its `allowExecution=false` check. Do not
  run it merely to preview inputs. Configure the approved route/cache first.

Do not treat this section as a currently ready one-command sweep.

## 10. Gate A preparation and target measurements

Follow [gate_a/README.md](../gate_a/README.md) and its [target guide](../gate_a/target/README.md).
The relevant entries are:

1. `run_create_timing_solver`: deliberate timing-solver setup/build permission.
2. `run_check_replay_convention`: configure the genuine replay comparison inputs.
3. `run_prepare_library` and `run_check_caps`: configure eligibility and cap evidence.
4. `run_export_library`: export the frozen target input payloads.
5. `run_prepare_dry_run`: prepare the experiment protocol using measured calibration.

Configure their input variables before execution; their existence is not evidence
that commissioning is complete. Desktop replay and SCALEXIO replay/memory-load
measurements are separate evidence. A generated library or protocol does not prove
target timing, cap equivalence or real-time compliance.

## Stop/resume checklist

| Reported condition | Action |
| --- | --- |
| Compatible completed stage | Skip it |
| Missing/interrupted stage | Resume only that stage after dependencies are ready |
| Unverified legacy evidence | Establish the missing provenance; retain the file |
| Changed input/config/route | Review stale scope; no unannounced rebuild/overwrite |
| Completed numerical failure/unresolved reference | Retain and report the outcome |
| Merge conflict | Keep both sources; resolve the identified key before publication |
| Failed publication | Review recovery information; preserve the old usable bundle |
| Insufficient calibration/features/folds | Report ineligibility; do not manufacture a pass |

Do not repeat passed checks, recollect good data, delete completed studies or
rebuild solvers simply to restart the workflow. The next run should add only the
missing compatible work.
