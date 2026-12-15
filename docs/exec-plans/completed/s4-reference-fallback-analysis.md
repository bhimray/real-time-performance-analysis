# S4 Family 1 reference fallback implementation

## Purpose and plan

Implement the approved separate fallback analysis. Baseline: selected Family 1
records and existing warm/cold online replay, five-state physical-input desktop
OCP. Preserve DEV-03/04 and all other numerical baseline differences; this enables
the A5 campaign fallback settings, without correcting controller equations.

1. Inspect existing kernels, saved-result schema and installed acados options API.
2. Reuse create_solver/reference_for through isolated FUNNEL/ROBUST/QP200 routes.
3. Read executed QP statistics and enforce conditional fallback ordering.
4. Compare identical cohorts and connect campaign choice to labels/checks.
5. Validate with small fixtures/static checks and verify baseline cache eligibility.

## Progress

- Installed pinned AcadosOcpOptions/AcadosOcp sources support the requested options.
- Separate scripts, output map and helper package implemented. No numerical
  reference solver calculation was copied or replaced.
- Native caches use explicit route suffixes; original cache files are untouched.
- Existing replay, MIRROR and PROJECT cache metadata matched before/after the
  opt-in builder additions, using each record's saved environment.
- Targeted tests cover installed options objects (no solver), ordering, counts,
  missing evidence, execution guard and baseline-only source comparison.
- Eight targeted tests passed. Scoped Code Analyzer checks covered 31 MATLAB
  files; only two pre-existing create_solver advisories remain after fixes.

## Discoveries

Reference results already retain SolverOptions, Statistics and full attempts.
Reference can alias FromStart/Continuation, requiring deduplication for QP counts.
The solver loader already compares generation source, so optional new code must
not invalidate the unchanged baseline generation path.

## Decisions

Baseline source comparison excludes only two marked opt-in fallback blocks;
fallback comparisons retain them and track the new option helper. Numerical/build
code outside those blocks remains protected. Existing baseline generator code is
otherwise unchanged. Configuration and toolchain checks remain in force.

Use complete saved data, not an approval flag, to clear fallback review. Attempt
FUNNEL, then ROBUST/QP200 when prior QP diagnostics exceed 1%. Select one route
for the cohort. After applicable options are exhausted, report remaining poor
resolution honestly: Check 10 does not impose a target success rate.

## Outcomes and limitations

Implementation-stage checks only. No solver build/load/solve, simulation, recorded
MAT generation, QP report or reference comparison was executed. Runtime numerical
outcomes, route solver compilation and coverage remain unverified. Baseline cache
metadata checks reused saved environments, not fresh compiler certification.

Next user action: run_inspect_qp_failures, then explicitly build/run the first
fallback when ready, compare saved results, and follow conditional routes as needed.
Full usage: scripts/s4/analysis/fallback/README.md. Restore only these scoped files
from the coordination backup/version control to undo; no native cache repair needed.

## Subsequent authorized QP-200 build diagnosis

The user authorized building/testing the QP-200 solver without running a reference
campaign. A direct attempt exposed MinGW failing to open a generated .obj.d
file at an absolute path length of 264 characters; its parent directory existed.
The longest generated dependency path was 272 characters. This is a Windows
compiler path-length failure, not a solver convergence or fallback-order failure.

The QP-200 native cache/model identifiers are now shortened to
mirror_funnel_qp200 (or project_funnel_qp200). Scientific result-folder names and
all numerical settings remain unchanged. Five existing baseline/FUNNEL/ROBUST
cache records retained metadata compatibility after the source change.

The retry built and loaded the native solver successfully. Actual settings were
validated: FUNNEL_L1PEN_LINESEARCH, MIRROR, epsilon 1e-8, HPIPM ROBUST, QP limit
200, SQP limit 500 and A5 reference tolerances. A further AllowBuild=false load
successfully reused the cache. No solve, reference campaign or result generation
was performed. The old incomplete long-name cache was left untouched.

Build logs are in the coordination workspace fallback_build_diagnosis directory:
build_attempt.log (failure) and build_after_fix.log (successful build).