# Selected-reference costate-sign calibration (check 08)

## Scope and baseline
Implement A9.8/S3b check 08 from persisted selected records and saved resolved
references. Preserve five-state/N40 physical-input source equations and existing
reference/refine routines (DEV-01/02/03/04/06). Decode raw lam lower-minus-upper for
this check; do not change the existing opposite telemetry convention (DEV-14).
The baseline lacks terminal inequalities; calibration reports this scope explicitly.

## Plan and acceptance
1. Reuse exact source/config/start matching and reference options/variant checks.
2. Require resolved saved bases, finite full final iterates and actual row metadata.
3. Reuse the reference solver and refine for ten +/- launch-state perturbations,
   all initialized independently from the same base final iterate. Freeze all other
   problem data. Retain every error/exclusion; do not create missing base studies.
4. Compare every row identity/state and central cost differences to raw lbx-ubx;
   retain the existing 1e-3 scales/error criterion and ten eligible distinct records
   per start. Add progress, summary, explicit inputs, central outputs and documentation.
5. Run only small synthetic validation and changed-file static checks. No native
   solver creation/build/solve, real data analysis, or scientific result generation.

## Progress
Implemented and focused validation completed on 2026-12-08. Actual calibration evidence remains pending the user run.

## Discoveries and decisions
Existing refine/reference_solve already restores a supplied full iterate while keeping
stage data fixed. Metadata.Rows supplies actual activity states, so no reclassification
or guess proxy is needed. Stage-0 lam has lower/upper parts followed by slack-positivity
multipliers: subtract the saved stage-0 slack count before locating the upper part.
Only a resolved base is a calibration reference; ref_loose/unresolved cannot certify
finite differences. Insufficient eligibility is unverified. A matching cache is reused,
and no factory retry/build occurs implicitly. Exact saved options prevent accidentally
using a different reference fallback. Source records and model/campaign signs stay intact.

## Validation, recovery and outcomes
Synthetic in-memory MATLAB validation passed: slack-aware raw multiplier decoding,
known central-difference sign/gradient, ten eligible distinct records, reversed-sign
failure, insufficient eligibility, row-order independence, duplicate/missing/changed
activity rows, frozen-data identity, inaccurate perturbation exclusion, mismatched
base record/profile, duplicate IDs and the disabled-execution guard. All eight
changed MATLAB files passed checkcode with zero findings. No reference solver was
created, built, loaded or called. No actual recordings were analyzed and no scientific
MAT/CSV/plot/report output was generated. Model equations, saved sources, existing
controller costate sign and campaign files remain unchanged.

Original-byte backups and concurrency-checked scoped writes preserve unrelated
work. Restore only touched files from those backups if needed; never reset the tree.
The next user action is running the entry after choosing a matching reference cache.
Real numerical sign/eligibility evidence is not established by implementation tests.
