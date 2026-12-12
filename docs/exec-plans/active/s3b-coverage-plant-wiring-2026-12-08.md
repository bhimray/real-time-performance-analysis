# Reference coverage and full-recording plant invariant

## Purpose and baseline
Implement saved-evidence adapters for S3b checks 10 and 11. Preserve the selected
five-state/N40 physical-input baseline (DEV-01/02/03/04/06), reference_for equations
and A3 invariant/1e-9 threshold. GAP-02 remains an evidence claim boundary; DEV-13
means missing low-speed handling cannot be assumed fixed. ASM and nominal A3 are
different backends, and algebraic ASM speed error cannot independently test A3.

## Ordered plan and acceptance
1. Reuse the existing reference runner/factory for MIRROR and PROJECT with separate
   recording/profile/sample/start folders; validate actual options before execution.
2. Pair selected saved problems, variants and starts; retain unresolved and missing
   data. Report actual obstacle activity, cohort scope, recommendation and fallbacks.
3. Extract full native plant channels with explicit identities/units/policy; require
   independent nominal-plant provenance for a pass. Missing channels remain blocked.
4. Keep editable scripts, progress, summary and central overwrite semantics. Update
   dependent reference-path consumers without altering existing saved artifacts.
5. Validate small synthetic inputs and changed MATLAB sources only. No solver,
   build, analysis campaign, MAT/CSV/plot production or scientific result replay.

## Progress
Code wiring and focused validation completed on 2026-12-08. Real reference and
plant evidence remains pending; no scientific study was run.

## Discoveries
Both cache JSONs have exact Hessian, correct MIRROR/PROJECT, 1e-8 regularization,
MERIT_BACKTRACKING, 500 iterations and four 1e-10 tolerances. Folder presence does
not prove matching saved outcomes. Old output paths collide between variants.
Check 10 still had a hard-coded 100 count despite selected-cohort support. Check 11
had no data adapter/provenance distinction. Direct ASM measurement conversion
computes speed error algebraically, so it cannot certify the nominal invariant.

## Decisions
No source/model/solver settings or caches changed. Separate variant outputs and
verified legacy candidate lookup preserve old artifacts. Recommendation is recorded
in the check report; no campaign is changed implicitly. Missing plant identities,
unknown clocks and low-speed policy are explicit blockers. Signal map names are
an editable recording contract, not claims of measured channel availability.

## Validation, recovery and outcomes
Synthetic in-memory validation passed for exact record/start/profile matching,
wrong-profile/options rejection, incomplete pairing, one-family counts, resolution
and iteration tie-breaks, unresolved/unknown activity retention, independent nominal
plant drift, ASM non-certification, missing identities, exact clocks, and persistent
low-speed exclusion. Changed-file static analysis findings were resolved in the
affected paths; final static check includes the three dependent profile selectors.
No solver was created, built or run. No actual recording was replayed or analyzed;
no scientific MAT, CSV, plot or check report was generated. Plant-channel availability
is not inferred: actual missing signals will be reported blocked when the user runs
the script. The implemented default contract does not assert they are recorded.

The initial test fixture was isolated in a function after an existing base-workspace
variable shadowed upper; no user workspace variable was cleared or changed.

Original-byte backups and a concurrency-checked payload preserve unrelated
work. Only touched files may be restored from the scoped backup; never reset the
working tree. Real data availability/coverage remains pending user-run studies.
