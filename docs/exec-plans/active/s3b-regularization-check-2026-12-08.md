# Selected-sample regularization neutrality (check 13)

## Scope and baseline
Wire selected frozen records and matching saved online outputs to the existing
test_no_regularize factory and checkRegularizationNeutrality predicate. Preserve
five-state/N40, physical input units and selected online CONVEXIFY baseline
(DEV-01/02/03/06 and GAP-02). No solver/model/cache settings are modified.

## Ordered plan
1. Match exact record/config/start and require saved genuine iteration zero.
2. Validate isolated test settings; restore the same initial iterate and frozen
   stage data; reuse solve_record for a single explicitly enabled test solve.
3. Aggregate each start separately over selected recordings, retaining failures,
   original IDs and missing inputs. Keep 20-distinct-sample and 1e-6 equality rules.
4. Add progress/summary, central output paths and future saved option provenance.
5. Validate small synthetic fixtures and changed-file syntax only. Do not build,
   instantiate/run a solver, replay real data or produce scientific results.

## Progress
Implemented and validated on 2026-12-08. Actual study execution remains pending the user run.

## Discoveries
Old onlineReplay outputs did not consistently save actual solver options. A saved
Config alone cannot prove regularization was the sole difference. The test variant
and factory already exist; no new solver formulation is needed. Genuine initial
iterates are already in saved online results and must be reused, not final iterates.

## Decisions
Legacy replays remain usable for descriptive comparisons, but cannot pass settings
provenance without actual saved options. Future outputs retain those options. No
old data is changed/regenerated. Missing cache/input produces errors, not automatic
replay/build/retries. Explicit campaign/model correction remains a separate request.
Enabled user entry defaults differ from safe disabled reusable-helper defaults.

## Validation and outcomes
Focused synthetic in-memory MATLAB checks passed: exact source/config/start replay
matching, preservation of raw status-4 failures, missing/error inputs, genuine
initial-snapshot availability/finite checks, actual-options equality/rejection,
existing 1e-6 first-input comparison, numerical-failure masks, missing options/input
completeness, unique IDs and the disabled-execution guard. All seven changed MATLAB
files passed checkcode with zero findings. A lightweight source-order check also
verified that execution and initialization guards precede native solve calls.
No solver handle was created, built or called; no real recording was loaded for
analysis and no scientific MAT/CSV/plot/check output was produced.

The initial read-only MCP readiness request stalled; after the user confirmed MATLAB
was idle, one retry succeeded. Validation then used the existing session. Unrelated
documentation-index changes detected during validation were preserved.

Original-byte backups and checked payload protect unrelated changes.
Recovery restores only this payload's touched files; never reset the working tree.
The user will run real experiments after a matching test cache/data are available.
