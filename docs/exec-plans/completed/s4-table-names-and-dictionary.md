# S4 table naming and dictionary

## Purpose and scope
2026-12-28: rename ambiguous S4 readiness/statistical/model fields and document
maintained tables in scripts/s4/processing/README.md. Preserve A8 columns,
descriptor feature definitions, exact-label/cohort masks and numerical algorithms.
No DEV/GAP baseline correction, solver generation or target execution is included.

## Progress
- Inspected producers and repository-wide .m consumers; current MATLAB MCP connected.
- Renamed readiness, H-T/H-F, ridge metadata and descriptive-summary fields.
- Updated target-partition fixtures; added synthetic output-contract tests.
- Documented table purposes, producer runners, consumers, row/column meanings.
- Completed: 22 scoped synthetic tests passed across testS4TableNames, testHTTargetTables and testS4Family1.
- MATLAB checkcode reported no findings in the eight changed source/test files.
- Production .m reference scan found no remaining obsolete field consumers.

## Discoveries
Descriptor completeness counts launches in descriptor progress but label rows in
readiness. DS2 availability accepts log10(0)=-Inf, while regression requires finite
predictors. Existing saved files retain their old schemas until explicitly rebuilt.

## Decisions
Use explicit field names without legacy aliases. Preserve unrelated edits, raw
recordings and existing derived evidence. No campaign fitting is run for renaming.
Recoverable source backup: local Temp/s4_table_names_lyrj621o.

## Outcomes
Verified on MATLAB R2026a Update 5. Three new schema/count tests and 16 existing
Family1 tests passed first. Three target-partition tests initially exposed a
pre-existing leading comma in selectHTTarget.m; removing only that comma allowed
all three to pass on rerun. No recorded datasets, scientific results or solver
binaries were regenerated. Existing saved schema requires explicit rerunning of
affected preparation/processing stages. No numerical-mask or algorithm changes.
The main S4 README links the detailed table dictionary in processing/README.md.
