# plotting

`run_plot_processing` reads the saved dataset and does not run a solver or save
figures automatically. An unavailable per-run trace (`[]`) is retained as missing
evidence by dataset assembly. Its online-effort panel displays "No saved run trace
available" instead of attempting dot indexing. Malformed traces receive an explicit
invalid-trace message. Other panels and valid runs remain available.

For the required S4 online-effort figure, supply genuine saved traces with numeric
Time_s, Iterations and matching finite ActivityState rows through the existing
RunEvidenceFile manifest, then explicitly reassemble the dataset. Missing traces
are not reconstructed from selected samples or silently presented as complete runs.

```text
run_plot_processing.m
```

One objective per function/runner. See [S4 workflow](https://github.com/bhimray/real-time-performance-analysis/tree/refactor/reproducible-workflows-2026-12-06/scripts/s4) and the parent README. Outputs resolve through ecu.io.dataRoot()/S4/F1. Read-only processing does not construct solvers; execution/build flags are explicit.
