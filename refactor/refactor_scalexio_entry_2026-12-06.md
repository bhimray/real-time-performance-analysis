# SCALEXIO entry-point refactor â€” 2026-12-06

## Objective and boundaries
Keep the script as assigned variables plus one analysis call. Extract orchestration
into one reusable function; keep plotting separate. No recording reproduction,
MAT/plot generation, controller edits or numerical changes are authorized.
Retain the current five-state baseline, archived configuration, strict recorded
initialization gate and replay semantics. DEV-01 through DEV-06 are preserved;
this is an interface refactor, not a correction of assignment deviations.

## Ordered steps
1. Extract import/configuration/solver/replay/export orchestration.
2. Simplify the script; document explicit options and separate plotting.
3. Add single-responsibility/reuse guidance to the canonical coding standards.
4. Check only changed code and confirm protected replay kernels are unchanged.

## Acceptance and recovery
Script has no solver/import/save/plot implementation. Function accepts a path or
imported data plus configuration struct or manifest path, returns existing results,
and saves only when OutputFolder is supplied. Omitted SampleIndices means all
samples, as before. A supplied dedicated offline solver avoids solver creation;
the solver is reset/mutated by existing replay code. Startup remains an explicit
prerequisite; no hidden path changes. Revert only this task's changes if needed.

## Progress and evidence
Completed extraction, runner simplification, README and canonical guideline updates.
MATLAB MCP check_matlab_code returned no issues for analyze_scalexio.m and the
runner on 2026-12-06. Six protected implementation hashes below still match.
A scoped structural check confirmed one analysis call in the runner, no embedded
load/build/save/plot implementation, and one primary function in the new file.
No replay, native solver build, MAT export, plots or numerical regression ran.
Numerical equivalence is supported by unchanged kernels, not a new experiment.
The requested .agents/matlab-coding-standards.md does not exist; the canonical
standards in docs/references/matlab-coding-standards.md were updated instead.
Next runnable step, only when results are requested: startup_project, set runner
variables to a matching recording/configuration, then run the script. Plot separately.

## Protected implementation hashes before extraction
- `run.m`: `daf1bb0520b9d6485f28a9aa59feb51cef2d9e67805133eac7d5d460dbb7bcae`
- `replay_setup.m`: `4cf681c311bcf1227818ac5ad4f1f0320e4544b56ce1a2ab85cd23d1a9b7dc4c`
- `solve_record.m`: `94240bf019ccf29bcab35163750c9ade534cbdb9a16e2944badf0d64ae08ca8b`
- `require_recorded_initialization.m`: `d75a066e68da5aee5b1809ed912c2076d637568c6e49e63a7696df1bf8f79d59`
- `import_data.m`: `1af69bfd8daded85f2ee86bf1f0dd52e266f99ab1f1f95e3e280f7a0c251186d`
- `save_results.m`: `1cdcc5e3afd6ea6206799fc0d9c4a4b5f43dc24d8ee9340e395ffb71e21f4c7f`
