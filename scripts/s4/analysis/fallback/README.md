# S4 Family 1 reference fallback analysis

Separate fallback evidence reuses existing selected problems, saved online replay
and `reference_for` calculations. No SCALEXIO recollection or replay regeneration
is needed solely for these desktop reference fallbacks. No solver was built/run
while implementing this workflow.

## Map and sequence

| Entry script in scripts/s4/analysis/fallback | Purpose |
| --- | --- |
| run_inspect_qp_failures.m | Read saved reference attempts; report executed QP counts and nonzero status fraction |
| run_fallback_references.m | Run one campaign route for all selected records and both warm/cold starts |
| run_compare_fallbacks.m | Read baseline/fallback results and save a campaign-wide choice |

```text
data/S4/F1/analysis/
  reference_comparison/reference_choice.mat        original MIRROR/PROJECT decision
  <recording>/run_reference/<profile>/...          original results, preserved
  fallback/
    README.md
    qp_failure_summary/<profile>_<route>/          inspection MAT and CSV tables
    reference_mirror_funnel/
      <recording>/run_reference/reference_mirror/sample_XXXXXX/<start>/references.mat
    reference_mirror_funnel_robust/                 conditional route, same nesting
    reference_mirror_funnel_robust_qp200/           conditional route, same nesting
    comparison/fallback_comparison.mat             Scores, Trials, Choice
```

The MIRROR names above illustrate the current recommendation. PROJECT is supported
if that is the current baseline campaign recommendation. Route folders are created
only by requested execution, not as dummy data/placeholders. Native solver caches
are separate under `%LOCALAPPDATA%/ECUControl/offline/<profile>_<route>`.
For QP200 only, the native cache/model name is shortened to
`mirror_funnel_qp200` (or `project_funnel_qp200`) to stay below MinGW's Windows
dependency-file path limit. Analysis result-folder names remain unchanged.

## Run when ready

1. `startup_project`, then `run_inspect_qp_failures`. Default profile MIRROR and
   route baseline; it only reads references and writes its diagnostic report.
2. `run_fallback_references` with `referenceRoute="funnel"`. The script enables
   execution but building is false. Explicitly set `allowBuild=true` for the first
   creation of the separate solver; later runs reuse its matching cache.
3. Inspect that route by setting `referenceRoute="funnel"` in the inspection
   script. If its nonzero QP fraction exceeds 1%, run `funnel_robust` next.
4. If ROBUST still exceeds 1%, run `funnel_robust_qp200`. Conditional runs verify
   the preceding route's complete saved evidence before building/loading a solver.
5. `run_compare_fallbacks` reads both baselines, FUNNEL, and any conditional route
   folders. Missing/mismatched inputs block a decision, retaining all denominators.
6. Once Choice.Status is selected, normal `run_s4_labels` reads its reference root
   and base profile. Affected checks/refinement also carry the selected route/root.

FUNNEL changes globalization only. ROBUST additionally changes HPIPM mode; QP200
additionally raises the QP limit to 200. Regularization stays MIRROR/PROJECT,
epsilon 1e-8, exact Hessian, maximum 500 SQP steps and tolerances 1e-10.
The remaining recorded problem/configuration and initialization are unchanged.

## Reading the evidence

```matlab
saved = load(fullfile(analysisRoot,"fallback","comparison", ...
    "fallback_comparison.mat"),"artifact");
scores = saved.artifact.Scores;
trials = saved.artifact.Trials;
choice = saved.artifact.Choice;
disp(scores)
disp(choice)
```

Scores includes Profile, Route, ReferenceRoot, ExpectedTrials, Resolved, Loose,
Unresolved, warm/cold resolved fractions, mean iterations, executed QP iterations,
nonzero QP statuses/fraction and Complete. Trials keeps record/start identities,
outcomes, residual maxima, iteration counts and explicit errors.

QP fraction is the summed nonzero qp_stat count divided by summed executed
reference SQP/QP rows across unique reference attempts. Iteration zero is excluded;
aliases of the same returned attempt are counted once. Missing/truncated statistics
make the aggregate unknown. It is not the fraction of records with status 4, nor
the arithmetic mean of per-record failure fractions. All nonzero QP statuses are
reported under A5's diagnostic rule; the code does not invent a detailed cause.

The choice requires complete baseline/FUNNEL evidence and all applicable ordered
conditional routes. It selects most strict resolved cases, then fewer mean SQP
iterations; exact ties preserve baseline MIRROR-first order. There is no target
resolution pass rate after applicable fallbacks are exhausted. Low resolution,
loose and unresolved outcomes remain visible; there is no per-record switching.

## Freshness and preservation

Choices track input paths, sizes and modification times, including the original
baseline choice and reference files. Changed/missing inputs require a fresh saved
comparison; comparison itself never calls a solver. It does not rerun stale
references automatically. Existing labels/descriptors/tables/results are not
regenerated by implementing this workflow. After separately running and choosing
a fallback, regenerate labels and any dependent outputs that should adopt it.

Source: src/+ecu/+s4/+fallback and existing src/+ecu/+offline_analysis,
src/+ecu/+s3b/+offline_tools. Assignment: docs/references/requirements.md, A5 and
Check 10. This is the selected one-family cohort, not four-family certification.
