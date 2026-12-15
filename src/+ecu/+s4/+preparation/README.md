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

## Selected saved-analysis assembly helpers

| Function | Responsibility |
| --- | --- |
| assembleAnalysisDataset | Read current selected artifacts/choice and save the compatible dataset |
| selectedSampleMap | Reuse verified direct resultJobTick/native-row mapping |
| selectedDatasetTables | Validate and join one recording's saved tables and identities |
| attachLabelHistory | Copy saved SQP histories into A8 wide columns |
| analysisRunEvidence | Read explicit A9.11 evidence or retain unknown outcomes |
| datasetReadiness | Count eligible statistical rows/folds without fitting |

The original assembleDataset trial.mat workflow remains available.
Entry: scripts/s4/analysis/preparation/run_s4_assemble_dataset.m.

## Acquisition scene metadata

readSceneMetadata validates the recording_scene_metadata.json entry against the
actual acquisition attempt's requested instance, run manifest and applied readbacks.
It supplies commanded acceleration/profile provenance only; measured traffic speeds
remain authoritative. buildDescriptors passes the same metadata/recorded bindings
used by the selected analysis runner. No solver is called.
