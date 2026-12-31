# S4 prepared-cohort descriptor workflow

## Purpose and baseline

2026-12-28. User requested one understandable S4 pipeline, safe cleanup and an S4
requirement comparison. Retain current-five-state-N40-physical-input-v1 and shared
S3b numerical functions. DEV-01 and related recorded baseline differences remain.
This changes orchestration, data-path resolution and descriptor artifact contracts.

## Decisions

- prepared_dataset.mat supplies every S4 selection and full per-recording history.
- The standard descriptor entry remains run_s4_descriptors.m for current callers.
- Descriptor outputs live at S4/F1/descriptors/<recording>/descriptors.mat.
- Assembly validates and joins saved artifacts. Missing/stale descriptors stop it.
- Cache reuse requires matching prepared/readable/metadata/code fingerprints.
- Explicit recording filters support small debugging runs. Recompute is explicit.
- Required function calls have short purpose comments.
- Existing raw data, numerical study evidence and unrelated user changes require
  owner confirmation before deletion. Temporary fixtures are scoped to tests.

## Milestones

1. Audit callers and A8/S4/A16 requirements. Inspect existing user changes.
2. Add prepared-cohort descriptors, source identity and portable data references.
3. Make assembly consume saved descriptors and consolidate active entry scripts.
4. Run scoped static/contract checks and compare coverage with S4.
5. Present exact cleanup candidates for owner confirmation.

## Acceptance

Default descriptor execution covers all prepared manifest rows and preserves
blocked rows in the summary. Sample identities stay k=1:8:153. Reuse checks changes
to contents and calculation code; no solver execution is necessary. Assembly
cannot silently compute missing descriptors. Training/calibration and actual job
counts remain explicit. Full four-family/hardware conformance is not claimed.

## Cleanup proposed for owner confirmation

- Remove the two forwarding scripts only after callers use the canonical runners:
  scripts/s4/analysis/preparation/run_s4_prepare_selected_records.m and
  scripts/s4/analysis/preparation/run_s4_assemble_dataset.m.
- Retire assembleAnalysisDataset.m and its selectedDatasetTables/selectedSampleMap
  helpers together with tests/testAnalysisDatasetAssembly.m only after confirming
  no historical selected-cohort analyses need regeneration. The current functions
  and tests still have callers, so their removal is deferred.
- Inspect historical analysis/<recording>/selection and run_descriptors folders for
  data duplication after the new descriptor outputs are validated. Preserve all
  run_reference, run_online_replay, run_labels and raw MeasurementData evidence
  until an explicit migration/deletion decision is recorded.
- Do not remove the entire analysis/ tree. It contains scientific reference and
  label results, checks, tables, and manual analysis tools.

## Progress

Source/caller and requirements inspection completed. Implementation staged.
Verification and final evidence are pending.

## Discoveries

The old descriptor batch selects analysis/*/selection files, while assembly uses
prepared.Selections and recalculates descriptors. Old selections embed a different
computer's absolute paths. Metadata and documentation include historical subset
claims; updated entry documentation distinguishes the official workflow.

## Recovery

Original affected files are copied to a temporary backup before publication.
Reverting this refactor requires those scoped copies, never a repository reset.
Old descriptor outputs lack the new identity and require explicit recomputation.
Preparation must be rerun once to save source hashes. Existing solver trials can
be reused when their original record/configuration/build identities still match.

## Outcomes

Pending scoped verification and owner confirmation of cleanup candidates.

## Cleanup executed

Owner explicitly authorized deletion. Removed six obsolete subset code/test files,
three SHA256-identical CSV duplicates, and twenty per-recording selection and
run_descriptors folders under data/S4/F1/analysis. Recoverable copies are in
Windows Temp/s4_cleanup_zpproikp. Historical subset inspection requires those
selections to be regenerated explicitly if used again.

Seven new workflow contract tests and the metadata identity/readback test passed.
Source checks found no executable callers of the removed functions. Full-cohort
regeneration and end-to-end assembly remain pending. The existing readiness CSV
lists 60 recordings, 59 partial with 822 selected jobs and one blocked.
