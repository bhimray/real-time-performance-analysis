# A8 writer wiring from saved selected studies

## Scope and plan
2026-12-08: preserve current solver/controller baseline, temporary activity proxy,
label formulas and descriptor values. No DEV/GAP correction is in scope.
1. Load selection plus saved indexed label/descriptor results.
2. Match recording/sample/start/time keys, copy saved iteration histories into
   A8 wide columns, and retain descriptor availability and source metadata.
3. Delegate export to existing writeTables, preserving progress/summary and
   recording-based overwrite. Reject missing/failed selected inputs.
4. Validate with small synthetic fixtures and OutputFolder="" only. Do not run
   a real batch or create scientific exports, labels, descriptors or solver data.

## Progress
Implemented. Three changed MATLAB files passed syntax checks with zero errors.
Small synthetic checks passed for selected-only ordering, warm/cold pairing,
exact history copies, NaN/proxy/availability preservation, declared split retention,
failed-input/time/history/missing-descriptor rejection and existing-writer schema
validation with OutputFolder="".

## Decisions and discoveries
Labels store two rows plus separate warm/cold iteration history tables per sample.
Descriptors already contain family/instance and a column-set contract. Saved split
metadata is authoritative; missing split uses an explicit configurable unspecified
marker rather than invented training/evaluation membership. Unknown descriptor
values stay unchanged and availability travels with the export.

## Outcomes
Code and focused validation complete. No real batch, exports, analysis or solver
execution ran. User will run the real writer. Existing writeTables is unchanged;
scoped pre-edit backups preserve unrelated work and scientific artifacts.
