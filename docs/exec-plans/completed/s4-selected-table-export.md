# Selected S4 table-export destination repair

## Purpose and scope

Fix run_s4_assemble_dataset failing at ecu.s3b.support.publish after reading all ten
recordings. Preserve current-five-state-N40-physical-input-v1 and DEV-03/04; no
controller, solver, label, reference or descriptor calculations change. User chose
to keep the existing dataset folder and export combined tables under analysis.
Review covers selected dataset handoff, v1_process and rate_fits, not all S4 gates.

## Progress

Verified live MATLAB MCP and read S4 steps 1-4, storage/coding policies and baseline.
Traced assembly -> writeTables -> publish. Inspected the already saved partial MAT
artifact through loadDataset and the in-memory A8 schema check, without processing.
Added analysisTableFolder and routed combined exports/row identity there. Dataset,
readiness and datacard stay in data/S4/F1/dataset; no processing runner path change.
Added ExportTables=false for the selected dataset MAT save to avoid duplicate generic
label/descriptor CSVs. Default artifact saving and publisher restrictions remain.
Updated dataset/analysis maps and processing/preparation guides.

## Discoveries

The assembler passed its dataset output folder to a writer whose publisher only
accepts analysis descendants. MAT/readiness/datacard were saved before that error.
S4 specifies the required artifacts, not an exact folder layout. Existing table
workflow uses analysis/<recording>/run_write_tables; reporting already uses sorted
first_to_last_count_recordings campaign names. Reuse those conventions.

The partial dataset contains 100 labels, 50 descriptors, 10 recordings, training
IDs 1-5 only. Each label target has 73 exact finite rows. Twenty-five prediction-error
norms are finite; the other 25 have recorded warm tick/shift disagreement, retained
as NaN by the approved temporary policy. Thirty-nine of 50 warm histories have a
valid endpoint for rate fits; real-data tail fitting was not executed.

## Decisions

MAT/default processing input: data/S4/F1/dataset/dataset_v1.mat, unchanged.
Combined exports: analysis/<first>_to_<last>_<count>_recordings/run_write_tables.
analysisTableFolder is read-only, validates central analysis ownership and simple
recording names, and resolves before per-record processing/writes. Single-record
cohorts reuse their recording/run_write_tables path. Dataset.TableOutputFolder and
the datacard identify the CSV/JSON destination. No new UUID, output-root exception,
implicit relocation, solver execution, old-file cleanup or results regeneration.

## Requirements audit and limits

Assembly preserves A8 order, SQP histories 0:60, exact recording/job/native-time keys,
reference source/staleness checks and declared development splits. Missing values
and unresolved labels stay visible. v1_process summarizes both targets and status,
branch/basin categories; plotting is separate. Rate fitting implements the positive
warm tail, same obstacle state, exclusion reasons, >=4 points, natural-log least
squares, q/R2 and first-step ratios. Its saved per-record Fits table does not yet
carry a basin-flag/share summary; the requirement to report flagged share remains
a reporting gap outside this path-only correction.

This selected cohort is not the full S4 first batch (F1 training 1-20 plus
calibration 151-160) or the fixed k=1:8:153 set. No calibration means H-T/H-F cannot
be declared ready. Explicit closed-loop outcome/trace evidence and matching
A9.12 timing are missing; descriptive processing does not certify these. The
temporary job-based norm is not verified physical-time alignment during overruns.

## Outcomes and recovery

Eight existing scoped assembly/handoff/rate-tail synthetic checks passed. Four new
export-location tests passed, including names/order, dataset/raw/sibling roots,
traversal and malformed identifiers. Five MATLAB files had zero Code Analyzer
issues. ExportTables=false parsed successfully in no-write mode. Real-data MAT
loading and A8 schema checks passed. No full real assembly, table exports, solver,
regression fits, figures or statistical analysis was run for validation.

Next user sequence: run_s4_assemble_dataset; v1_process; rate_fits. Inspect readiness
and exclusions; do not treat successful execution as full S4 compliance. Existing
partial-run files remain untouched until explicit rerun replaces its own artifacts.
Scoped original hashes/backups are in the coordination s4_assembly_export_fix
manifest/before directory. Restore only published files to undo; no git reset.
