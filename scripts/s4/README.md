# S4 Family 1 workflow

Use the prepared cohort as the selection source for the S4 dataset. All recording
paths resolve through ecu.io.dataRoot(). Run startup_project before the runners.

| Order | Runner | Input and output |
| --- | --- | --- |
| 1 | preparation/run_prepare_acquisitions.m | Raw recordings to verified readable MAT files |
| 2 | preparation/run_prepare_dataset.m | recordings.csv to prepared_dataset.mat |
| 3 | preparation/run_prepare_scene_metadata.m | Acquisition evidence to recording_scene_metadata.json |
| 4 | preparation/run_studies.m | Prepared jobs to saved replay/reference/label trials |
| 5 | analysis/offline_tools/run_s4_descriptors.m | Prepared jobs to descriptors/<recording>/descriptors.mat |
| 6 | preparation/run_assemble_dataset.m | Saved trials and descriptors to dataset_v1.mat and A8 CSVs |
| 7 | processing/v1_process.m | Label/status tables and outcomes |
| 8 | processing/rate_fits.m | Per-solve tail convergence rates |
| 9 | processing/htf_analyze.m | H-T/H-F models and calibration comparisons |
| 10 | plotting/run_plot_processing.m | Saved-data figures |

The descriptor step is independent of reference solving and may run before step 4.
The first batch is training IDs 1?20 and calibration IDs 151?160, with separate
warm/cold recordings. Every recorded trajectory contributes available jobs
k=1:8:153. Missing jobs retain explicit coverage issues. Expected maximum coverage
is 60 trajectories and 1200 descriptor launches for one family.

## Preparing presentation slides

Read the [presentation reference](PRESENTATION_GUIDE.md) before drafting slides.
It records plain-language terminology, exact iteration choices and prices,
metric/axis interpretation, slide wording and a dated result snapshot. Explain
settings explicitly instead of assuming the audience knows internal terms.

## Descriptor settings and reruns

The descriptor runner reads every entry in prepared_dataset.mat. Set recordings to
an explicit string list for debugging; empty means the full prepared cohort.
Set recompute=true to replace existing descriptor artifacts deliberately.

With recompute=false, existing artifacts are reused only when the prepared MAT
checksum, readable checksum, acquisition metadata, signal map and calculation code
match. A stale artifact is reported as blocked, with the instruction to recompute.
No stale cache is accepted automatically. descriptor_progress_Summary.csv records
saved/reused/blocked status, split, sample count, feature availability and errors.

After this refactor, rerun run_prepare_dataset once to capture readable-content
hashes and portable paths. This imports existing recordings without solving the
optimization problems. Then run run_s4_descriptors. Assembly requires these saved
artifacts and validates them before reading labels; it does not generate features.
Existing label trials remain subject to the current frozen-input identity checks.

## Historical inspection scripts

The copied S3b inspection scripts under analysis/ describe the former time-window
subset and its saved evidence. They are not the standard full-cohort execution
path. The duplicate subset prepare/assemble entries and their retired assembly helpers
have been removed. The [cleanup record](../../docs/exec-plans/active/s4-cohort-descriptor-refactor.md)
records removals and retained historical evidence. Raw recordings and acquisition
provenance are scientific evidence and must be reviewed before any deletion.

## Requirement boundaries

This is an F1 implementation using the selected five-state/N40 physical-input
baseline. Full S4 also requires F2?F4, expansion, state sweeps, timing normalization,
Gate A preparation and target evidence. Descriptor generation alone does not prove
those deliverables complete. See [S4 requirements](../../docs/references/requirements.md#s4-nov-30dec-4--dataset-v1-state-dependence-gate-a-preparation),
[baseline deviations](../../docs/references/implementation-baseline-and-deviations.md),
and the [regeneration guide](HOWTO_regenerate_v1.md).

## Table names and purposes

The [table dictionary](processing/README.md#table-dictionary-and-naming-contract)
records each maintained output table, its purpose, producing runner/function,
consumers, row definition and named columns. It also documents the current field
renames and the difference between descriptor availability and fitting eligibility.
