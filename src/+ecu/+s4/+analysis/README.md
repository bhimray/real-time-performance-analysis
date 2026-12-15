# Small S4 analysis subset helpers

| File | Role |
|---|---|
| listRecordings.m | Exact ten-input index, using existing readable sources |
| readIndex.m | Explicit CSV parsing and identity schema |
| prepareSelections.m | Bounded native-window selection, saved once for every study |
| requireSelections.m | Ten-recording/five-samples-per-recording gate |
| compareReferences.m | Reuse existing Check 10 on both saved reference variants |
| referenceDecision.m | Gate the existing recommendation; no independent scoring |
| readReferenceProfile.m | Require a current saved decision before labels/checks |
| inspectSamples.m | Recorded-data figures only |

Run order and output map: [S4 analysis guide](../../../../scripts/s4/analysis/README.md).
Numerical kernels remain in ecu.s3b and ecu.offline_analysis. The new helper in
sample_analysis/selectWindowRecords is the extracted existing time-window selector;
legacy collection uses the same algorithm. No solver builds/runs during validation.


Fallback campaign diagnostics/choice are in the sibling +fallback package; readReferenceProfile now returns the selected base profile, reference root and route.
