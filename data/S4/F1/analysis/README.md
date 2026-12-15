# analysis — S4 data map

Producer: scripts/s4 and src/+ecu/+s4. MAT variable: artifact. Read input identities, configuration, statuses and exclusions in the saved objective.

## Combined selected-cohort tables

`run_s4_assemble_dataset` writes combined A8 exports to
`<first>_to_<last>_<count>_recordings/run_write_tables/`, using sorted recording
names. Contents: labels.csv, descriptors.csv, descriptor_columns.json,
labels_row_identity.csv and tables.json. Existing per-record run_write_tables
destinations remain separate. The folder is created only when assembly is run.
The MAT dataset/readiness/datacard stay in [the existing dataset folder](../dataset/README.md).
Read TableOutputFolder in dataset_v1.mat for the exact combined export location.

Reproduction: follow scripts/s4/HOWTO_regenerate_v1.md in the matching GitHub revision. Solver tasks require explicitly enabled execution; saved-data processing does not solve. Derived files overwrite their own objective only.

[Source and workflow](https://github.com/bhimray/real-time-performance-analysis/tree/refactor/reproducible-workflows-2026-12-06/scripts/s4) | [Parent map](../README.md)

- [F1_0001_cold_run01_training_attempt01](F1_0001_cold_run01_training_attempt01/README.md)

- [F1_0001_warm_run01_training_attempt08](F1_0001_warm_run01_training_attempt08/README.md)

- [F1_0002_warm_run01_training_attempt02](F1_0002_warm_run01_training_attempt02/README.md)

- [F1_0003_warm_run01_training_attempt01](F1_0003_warm_run01_training_attempt01/README.md)

- [F1_0004_warm_run01_training_attempt01](F1_0004_warm_run01_training_attempt01/README.md)

- [F1_0005_warm_run01_training_attempt01](F1_0005_warm_run01_training_attempt01/README.md)

- [F1_0002_cold_run01_training_attempt01](F1_0002_cold_run01_training_attempt01/README.md)

- [F1_0003_cold_run01_training_attempt01](F1_0003_cold_run01_training_attempt01/README.md)

- [F1_0004_cold_run01_training_attempt01](F1_0004_cold_run01_training_attempt01/README.md)

- [F1_0005_cold_run01_training_attempt01](F1_0005_cold_run01_training_attempt01/README.md)

- [selected_checks](selected_checks/README.md)

- [reference_comparison](reference_comparison/README.md)


- [fallback/](fallback/README.md): separate saved-reference QP diagnostics, FUNNEL/conditional ROBUST studies and campaign comparison. Created route outputs preserve the baseline reference files.

- [fallback](fallback/README.md)

- [F1_0001_cold_run01_training_attempt01_to_F1_0005_warm_run01_training_attempt01_10_recordings](F1_0001_cold_run01_training_attempt01_to_F1_0005_warm_run01_training_attempt01_10_recordings/README.md)
