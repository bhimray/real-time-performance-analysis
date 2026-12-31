# state_sweep

```text
run_select_sweep.m
run_state_sweep.m
```

One objective per function/runner. See [S4 workflow](https://github.com/bhimray/real-time-performance-analysis/tree/refactor/reproducible-workflows-2026-12-06/scripts/s4) and the parent README. Outputs resolve through ecu.io.dataRoot()/S4/F1. Read-only processing does not construct solvers; execution/build flags are explicit.

## Preparation-blocked recordings

listTrials.m excludes empty or preparation-failed selections and prints
`ecu:s4:TrialPreparationBlocked` with the recording name and original issue.
It retains raw recordings and saved preparation evidence. This is an exclusion,
not a repaired recording. Malformed nonempty selections still raise an error.
If no valid trials remain, discovery stops with ecu:s4:NoPreparedTrials.
Run run_select_sweep again to select from the remaining valid prepared trials.
