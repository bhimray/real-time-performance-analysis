# Selected saved-evidence S3b checks

## Scope and plan
Wire 01/04/09/05/12a/12b to persisted one-family selections and saved outputs.
Preserve the chosen five-state baseline, solver settings, numerical comparisons,
minimum hard/eligible counts, residual tolerances and contraction definition.
1. Reuse existing saved-study matching and numerical predicates; add only evidence
   assembly and cohort orchestration. Global IDs include recording and source index.
2. Treat starts separately and retain every missing/failed selected input.
3. Recalculate labels only from saved reference pairs for the independent second
   result. Never invoke a solver or regenerate missing upstream studies.
4. Make cohort coverage explicit for the selected one-family data; retain legacy
   four-family defaults. Extend shared coverage support for future 03/10 wiring.
5. Check small synthetic fixtures and changed-file syntax only; no real analysis.

## Progress
Implemented. Nineteen changed MATLAB files passed syntax checks with zero errors.
Small synthetic checks passed for cap/prefix/residual/label/reference evidence
assembly, one-family selected coverage, unchanged legacy coverage, fixed minimum
counts, mismatch detection, retained input errors, full label-history equality and
status-4 stale-row exclusion. No real recordings or check entry points were run.

## Decisions and discoveries
Existing numerical functions were manual-evidence consumers. Genuine cap prefixes,
raw online statistics, label histories and reference Continuation statistics are
already saved. Reference activity must come from actual offline reference outputs,
not the historical descriptor guess proxy. Tolerances come from saved options or
saved online configuration and their source is retained. No build identity is
fabricated for old saved results. Status-4 stale residual rows are excluded only
where the existing convention identifies them.

## Outcomes
Code and focused validation complete. User runs real checks after inputs exist.
No solver, native build, real check/report, upstream study or scientific dataset
was generated. Scoped backups preserve unrelated work. Six requested entry points
are automatic; 03/10 now accept an explicit selected cohort but their saved-input
adapters remain outside this first wiring set.
