# preparation

```text
run_assemble_dataset.m
run_expansion.m
run_prepare_dataset.m
run_prepare_instances.m
run_studies.m
```

One objective per function/runner. See [S4 workflow](https://github.com/bhimray/real-time-performance-analysis/tree/refactor/reproducible-workflows-2026-12-06/scripts/s4) and the parent README. Outputs resolve through ecu.io.dataRoot()/S4/F1. Read-only processing does not construct solvers; execution/build flags are explicit.

| Script | Primary output |
|---|---|
| `run_prepare_acquisitions` | Readable recordings |
| `run_prepare_dataset` | `prepared_dataset.mat` |
| **`run_studies`** | **Per-sample solver study artifacts and labels** |
| `run_s4_descriptors` | Predictive descriptors |
| `run_assemble_dataset` | `dataset_v1.mat` |
| `v1_process` | Processed development data |
| `rate_fits` | Fitted rate models |
| `htf_analyze` | H-T/H-F analysis |
| `run_plot_processing` | Analysis plots |