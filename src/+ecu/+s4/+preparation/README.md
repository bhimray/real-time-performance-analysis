# +preparation

```text
assembleDataset.m
buildDescriptors.m
cohortIds.m
listTrials.m
prepareDataset.m
prepareInstances.m
runExpansion.m
runStudies.m
selectSamples.m
validateManifest.m
writeDatacard.m
```

One objective per function/runner. See [S4 workflow](https://github.com/bhimray/real-time-performance-analysis/tree/refactor/reproducible-workflows-2026-12-06/scripts/s4) and the parent README. Outputs resolve through ecu.io.dataRoot()/S4/F1. Read-only processing does not construct solvers; execution/build flags are explicit.
