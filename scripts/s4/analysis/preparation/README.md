# S3b recording preparation and sample selection

## Dataset and combined table destinations

`run_s4_assemble_dataset` keeps its MAT artifact, readiness and datacard in the
existing `data/S4/F1/dataset/` folder. Processing scripts retain that input path.
Combined table exports reuse the existing naming convention:

```text
data/S4/F1/analysis/<first>_to_<last>_<count>_recordings/run_write_tables/
  labels.csv
  descriptors.csv
  descriptor_columns.json
  labels_row_identity.csv
  tables.json
```

Names are sorted recording identities, without UUIDs or timestamps. A one-record
cohort uses analysis/<recording>/run_write_tables. TableOutputFolder inside the MAT
artifact and the datacard identifies the exact export path. The assembler validates
this location before reading the recordings or writing the dataset. No publisher
permission is widened. Generic dataset_v1_Labels/Descriptors CSV duplication is
disabled for the selected route; original MAT contents and other saver defaults
are unchanged. OutputFolder="" still performs no writes.

After the export-path fix, rerun run_s4_assemble_dataset, then v1_process and
rate_fits. References/labels/descriptors do not need regeneration for a path-only
repair. Files left by the earlier partial run are not automatically removed.

Run `startup_project` first. Edit inputs at the top of each run script.

```text
Raw SCALEXIO recordings
  data/S4/F1/MeasurementData/training/
  |
  +-- run_s4_prepare_recordings.m
  |     Prepare readable recordings while retaining recorded data.
  |     Identify Running and Stopping boundaries and native Task 2 timing.
  |     Missing Stopping aborts preparation; no invented endpoint.
  |     |
  |     +-- data/S4/F1/analysis/<recording>/preparation/
  |           <recording>_readable.mat
  |
  +-- run_s4_prepare_selected_records.m
        Inputs: readable recordings, matching configuration, time window,
                requested success count and random seed.
        |
        +-- ecu.s3b.preparation.prepareStudySelections
        |     Load readable data and prepare frozen solver-input records.
        |     Call the selector separately for each recording.
        |
        +-- ecu.s3b.preparation.selectStudyRecords
        |     Keep ALL recorded status 2 and status 4 samples.
        |     Select up to 10 obstacle-related status 0 samples.
        |     Prefer obstacle-active samples; fill with horizon encounters.
        |     Spread choices over time using the fixed random seed.
        |     Report a shortage if fewer than 10 eligible successes exist.
        |
        +-- data/S4/F1/analysis/<recording>/selection/
              <recording>_selected_records.mat
              selection_summary.md
              |
              +-- selection.Records : selected frozen solver inputs
              +-- selection.Samples : original IDs, times and selection reasons
              +-- selection.Config  : matching controller configuration
              +-- selection.JobTiming / Task2 : retained job-clock information
```

## Run in order

```matlab
startup_project
run_prepare_recordings
run_prepare_selected_records
```

Use the actual configured data root if `ecu.io.dataRoot()` points elsewhere.
Do not regenerate an existing preparation or selection unless needed.

## Read a saved selection

```matlab
recordingFolder = fullfile(ecu.io.dataRoot(), ...
    "S3b", "analysis", "rec1_030_warm");
selection = ecu.s3b.preparation.loadStudySelection(recordingFolder);

disp(selection.Samples)
```

## Important rules

- Default maneuver window: Running start through the end of Stopping.
- Original sample IDs and native timestamps are retained; IDs are not row numbers.
- Selection uses recorded statuses, not later desktop replay outcomes.
- The same selection rule applies independently to each recording; no family quota.
- Inputs are discovered under `analysis/<recording>/preparation`, not nested family folders.
- These preparation scripts do not run the solver or S3b studies.
- Derived files use recording-based names and overwrite their corresponding outputs.
- Keep raw recordings unchanged. Plotting and analysis are separate workflows.
- Follow the project AGENTS.md and linked MATLAB coding/storage guidelines.


## Assemble the selected analysis outputs for v1_process

This route reads the existing small selected cohort. It does not replace the
original `run_assemble_dataset` route that reads `studies/.../trial.mat`.

```text
analysis/selected_recordings.csv                   declared identities and splits
analysis/<recording>/selection/*_selected_records.mat
analysis/<recording>/run_labels/labels.mat         saved labels AND SQP histories
analysis/<recording>/run_descriptors/descriptors.mat
analysis/reference_comparison/ + fallback/comparison/
                  |
          run_s4_assemble_dataset
                  |
dataset/dataset_v1.mat                            MAT variable: artifact
analysis/<campaign>/run_write_tables/labels.csv + descriptors.csv
analysis/<campaign>/run_write_tables/labels_row_identity.csv
dataset/dataset_readiness.mat + dataset_readiness_HT.csv
dataset/v1_datacard.md                            actual selected-cohort scope
```

When ready, run:

```matlab
startup_project
run_s4_labels
run_s4_descriptors
run_s4_assemble_dataset
v1_process
```

Reuse compatible saved labels/descriptors instead of regenerating them. Assembly
does not call either generator or a solver. Its entry script is
`scripts/s4/analysis/preparation/run_s4_assemble_dataset.m`: inputs/options at the
top, then one function call. Empty outputFolder assembles only in memory.

### Contents and identity rules

`artifact` contains Labels, Descriptors, ColumnSets, Manifest, SampleMap,
RunOutcomes, Traces, Timing, ReferenceProfile/Route/Root, Cohort, Provenance,
Readiness and SourceFile. Labels retain all saved values and add eps_0...60,
rdiag_0...60 and obs_0...60 from the saved histories. Missing entries remain NaN;
the assembler does not compute labels, residuals or error curves again.

Labels and descriptors join by numeric instance, recording and verified k.
`k` is the recorded direct resultJobTick, mapped using the existing directSampleMap.
`source_record_index` retains the original native-row identifier used by the
selected analysis. `source_native_time_s` preserves exact recorded time. Label
result_run_id and SampleMap retain the recorded run identity. Do not rename the
first selected sample k=1 or round timestamps to manufacture this mapping.

Family/instance/split come from the explicit F1 assembly contract and recording
index; the descriptor's original family value is retained as source_family.
ActivityVerified reflects the saved activity_source; an old initialization proxy
does not become verified returned activity during assembly.

Missing label/descriptor files, failed label jobs, different selected records,
conflicting histories or stale/wrong reference sources block writing. Unresolved
reference LABELS remain valid retained rows; they are different from missing or
failed artifact-generation jobs. No sample silently disappears.

### Evidence and readiness

Missing run evidence is represented by numeric NaN flags/costs and
EvidenceStatus=unavailable, never Completed=false/true inferred from file existence.
Optional runEvidenceManifestFile is a CSV with Recording, RunEvidenceFile, pointing
to explicit MAT variables outcome and optional trace in the existing A9.11 schema.
Optional timingEvidenceFile reads saved normalized timing; applicability to the
current session is retained as a limitation rather than inferred or recalibrated.

The selected cohort is marked `Cohort.FullS4Dataset=false`. Its samples are not
claimed to follow 1:8:153 or cover all training IDs 1:20/calibration IDs 151:160.
Your current training-only subset can support descriptive v1_process summaries;
H-T/H-F need suitable calibration rows, features and eligible folds. Readiness.HT
lists exact DS2-complete training/calibration rows and folds for each start, target
and hard subset. It performs counts only, not regressions. H-F remains explicitly
unverified until its own required histories/cohorts are available. Existing
rate-fit and statistical code is unchanged.

```matlab
saved = load(fullfile(dataRoot,"dataset","dataset_v1.mat"),"artifact");
labels = saved.artifact.Labels;
sampleMap = saved.artifact.SampleMap;
disp(saved.artifact.Readiness.HT)
```

Repeating assembly replaces its own selected-cohort dataset/exports. An existing
dataset from the original/full workflow is protected; use a different outputFolder
and point downstream runners to it rather than overwriting that other dataset.
The original `run_assemble_dataset` and numerical analysis code remain unchanged.

MATLAB validation subsequently completed: six assembly-fixture tests and one
CSV/directory index-reader regression test passed; scoped Code Analyzer checks
were clean. Saved inputs were audited: 100 label rows and 50 descriptor rows match
selected identities and the chosen MIRROR/FUNNEL/ROBUST reference sources.
Current descriptors have no complete DS0/DS1/DS2 rows: missing scene telemetry and
unavailable previous-job history remain explicit. Only training splits are present.
No real dataset assembly, statistical analysis or result generation was run during
validation. Input contracts being valid does not certify predictor readiness.
