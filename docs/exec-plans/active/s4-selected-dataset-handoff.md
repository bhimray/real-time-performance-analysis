# S4 selected-analysis dataset handoff

## Purpose and baseline

Implement the approved bridge from current saved labels/descriptors to the
dataset_v1.mat used by v1_process. Preserve five-state N40 physical-input baseline,
all retained deviations including DEV-03/04, numerical labels/descriptors, solver
settings and the existing studies/trial.mat assembly route. No numerical correction.

## Plan

1. Verify saved artifact and identity/history contracts.
2. Reuse directSampleMap and existing artifact readers/export writers.
3. Retain missing outcome/timing evidence explicitly and assess statistical eligibility.
4. Add one single-call entry script and concise data/producer maps.
5. Small synthetic MATLAB validation when the session is available; no real assembly.

## Progress

- Source inspection completed; source-only implementation explicitly authorized
  after the minimal MCP check stalled. MATLAB validation deferred by user.
- Added saved-artifact assembly, pure table/history/map/evidence/readiness helpers,
  synthetic tests and run_s4_assemble_dataset.
- Required input paths, source/reference/config/sample identities and declared
  splits are validated before writes. Saved label histories are copied, not recomputed.
- Documentation/datacard distinguish selected cohort from full S4 first batch.
- Source-only structural checks completed initially; user subsequently authorized MATLAB validation.
- Six synthetic assembly tests passed; Code Analyzer reported zero issues in the
  nine initial scoped files. A CSV-versus-directory API mismatch in readIndex was
  found during the saved-input audit, corrected compatibly, and verified against
  both real index paths plus a new isolated regression test. The reader and updated
  test have zero static issues.
- Ten recordings audited: 100 labels, zero saved label errors, 50 matching descriptor
  rows, current reference provenance/timestamps valid. Outcomes: 63 resolved,
  15 loose and 22 unresolved references. Only training splits are declared.

## Discoveries

Saved selected analysis k values identify native recording rows. Formal S4 k comes
from direct resultJobTick and cannot be replaced by selected-row numbering. The
existing directSampleMap verifies clocks/run/job identities without requiring a
solver. Saved labels contain Histories; descriptor artifacts retain ColumnSets and
activity provenance. The declared selected-recordings CSV supplies explicit splits.

## Decisions

Retain source_record_index/native time and result run identity alongside mapped k.
Missing artifacts/failed label jobs block writing; valid unresolved-reference labels
remain present. Missing run flags/costs are NaN, not invented failures/completion.
Timing evidence remains explicit and not newly calibrated. Existing non-selected
dataset_v1 outputs are protected against overwrite by this selected-cohort workflow.
The old assembly path and statistical calculations are untouched.

## Outcomes and remaining work

Implementation and scoped MATLAB validation are complete. Seven targeted tests
passed. No real assembly, solver, plots, regression or processing was executed.

All 50 saved descriptor rows currently lack complete DS0/DS1/DS2 predictor sets.
The requested source is returned, but zero rows establish returned activity because
previous-job usability/tick matching is unavailable. The inspected saved reason is
missing/ambiguous/incompatible-native-clock history channels, not a proxy fallback.
Missing features include lead speed/deceleration, target speed, previous usable
iterations/cap/residual/activity and prediction-error norm. These are retained NaNs.

Next user action: run_s4_assemble_dataset can prepare the selected descriptive input
for v1_process. Actual raw-to-job mapping/output-write integration remains to be
exercised by that explicit assembly run. H-T/H-F require separate descriptor-channel
wiring/evidence and calibration data; those fixes are not silently included here.

Revert only the scoped files from the coordination workspace backups/version control
to undo. No scientific input/output artifacts were altered during implementation.
