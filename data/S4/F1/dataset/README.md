# dataset — S4 data map

Producer: scripts/s4 and src/+ecu/+s4. MAT variable: artifact. Read input identities, configuration, statuses and exclusions in the saved objective.

Reproduction: follow scripts/s4/HOWTO_regenerate_v1.md in the matching GitHub revision. Solver tasks require explicitly enabled execution; saved-data processing does not solve. Derived files overwrite their own objective only.

[Source and workflow](https://github.com/bhimray/real-time-performance-analysis/tree/refactor/reproducible-workflows-2026-12-06/scripts/s4) | [Parent map](../README.md)

- [instances](instances/README.md)

- [readable](readable/README.md)

## Selected analysis dataset

Producer: `scripts/s4/analysis/preparation/run_s4_assemble_dataset.m`, reusing saved
`analysis/<recording>/run_labels/labels.mat` and `run_descriptors/descriptors.mat`,
the declared selected_recordings.csv and current reference/fallback decision.

```text
dataset_v1.mat                 artifact: labels, descriptors, histories, provenance
dataset_readiness.mat         eligibility report; dataset_readiness_HT.csv
v1_datacard.md                 actual cohort, evidence and limitations
```

When MATLAB is ready, validate the new helper tests first. Then reuse/create saved
labels and descriptors, run run_s4_assemble_dataset, inspect readiness and run
v1_process. The assembler never calls a solver or recomputes labels/descriptors.

`k` is verified resultJobTick; source_record_index/native time preserve original
sample identity. Missing run outcomes/timing stay unknown. This selected training
cohort is not the full S4 first batch; H-T/H-F still need calibration/features/folds.
Existing datasets from the original assembly route are protected from overwrite.

```matlab
saved = load(fullfile(dataRoot,"dataset","dataset_v1.mat"),"artifact");
disp(saved.artifact.Readiness.HT)
```

[Full assembly workflow and variables](../../../../scripts/s4/analysis/preparation/README.md#assemble-the-selected-analysis-outputs-for-v1_process).
Seven targeted MATLAB tests passed and scoped Code Analyzer checks were clean.
The saved 100 labels and 50 descriptors match selected identities/reference choice;
current descriptor feature gaps and missing calibration remain statistical blockers.
No real dataset was generated during implementation or validation.

## Combined table export destination

The selected assembler keeps dataset_v1.mat, readiness and the datacard here.
Combined A8 labels.csv, descriptors.csv, descriptor_columns.json, tables.json and
labels_row_identity.csv are written under
`../analysis/<first>_to_<last>_<count>_recordings/run_write_tables/`.
The artifact field TableOutputFolder and v1_datacard.md give the exact path.
The existing per-record run_s4_write_tables outputs retain their own locations.
Generic dataset_v1_Labels/Descriptors CSV duplication is disabled for this route.
Old files left by a prior failed run are not automatically removed or refreshed.
