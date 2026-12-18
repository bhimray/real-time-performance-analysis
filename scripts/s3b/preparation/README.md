# S3b recording preparation and sample selection

Run `startup_project` first. Edit inputs at the top of each run script.

```text
Raw SCALEXIO recordings
  data/S3b/RECORDED_DATA/
  |
  +-- run_prepare_recordings.m
  |     Prepare readable recordings while retaining recorded data.
  |     Identify Running and Stopping boundaries and native Task 2 timing.
  |     Missing Stopping aborts preparation; no invented endpoint.
  |     |
  |     +-- data/S3b/analysis/<recording>/preparation/
  |           <recording>_readable.mat
  |
  +-- run_prepare_selected_records.m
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
        +-- data/S3b/analysis/<recording>/selection/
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
