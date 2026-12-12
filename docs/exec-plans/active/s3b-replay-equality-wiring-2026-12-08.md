# Selected saved-evidence replay equality (check 03)

## Scope and baseline
Wire the selected one-family cohort and saved frozen solves to the existing A9.1
comparator; preserve five-state/N40 physical inputs, stage layout and 1e-9 constants
(DEV-01/02/03/04, GAP-02/04). Do not substitute guesses for returned solver outputs.

## Plan
1. Match exact source/config/start and actual logged cap from native input metadata.
2. Reuse cap-200 replay or matching explicit saved cap trials without new solves.
3. Require complete returned iterate and genuine matching incoming initialization;
   retain absent data, partial diagnostics and cap provenance as explicit limitations.
4. Reuse runSavedCheck, cohort aggregation, progress, summary and central output guards.
5. Add future runtime Cap metadata; update guide and validate small synthetic cases
   plus changed files only. No real analysis/report generation/build/solver execution.

## Progress
Implemented and focused synthetic validation completed on 2026-12-08; actual check execution is outside this task.

## Discoveries and decisions
Current SCALEXIO importer deliberately has incomplete returned X/U and only partial
returned dual data. Optional RecordedIterate must be supplied only by actual complete
returned logs; this wiring does not create it or claim it is present. Older cap-200
online files lack per-trial cap stamps; explicit saved cap-study grids can be reused.
Canonical cold starts are counterfactual unless their iteration zero actually matches
the recorded incoming snapshots. Missing data stays blocked/unverified, never filled.
Selected-cohort policy is explicit and retains legacy cohort checks for manual evidence.

## Validation, recovery and outcomes
Synthetic tests passed for actual record/config/start matching, full returned stage
+layout, incoming snapshot equality, counterfactual-initialization rejection, genuine
+output mismatch detection, logged-cap matching, legacy online cap-stamp limitations,
+explicit cap-study fallback, exact native timestamps, missing incoming duals, nonfinite
+returned data and fast missing-data rejection without opening large files. Existing
+comparison scales/constants and selected/legacy cohort policies are retained.
+All eight changed MATLAB files passed static analysis after removing one redundant
+initialization found by Code Analyzer. No actual recording analysis, solver creation,
+build/solve, replay, report generation or certificate/campaign regeneration was run.
+
+Missing full recorded returned data is tested before opening replay/readable MAT
+files; partial diagnostics apply only where a cap-matched saved trial is processed.
+The current importer remains unchanged and does not manufacture RecordedIterate.
+
+Scoped original-byte backups and concurrency-checked writes preserve other
local/staged work. Source/selection/report files are not regenerated. Recovery is
limited to this payload's files; never reset the working tree.
