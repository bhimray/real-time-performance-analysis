# Six-state, normalized-input OCP alignment

## Authorization and preserved baseline
2026-12-31 user requested correcting DEV-01, DEV-03, DEV-05 and DEV-06 only:
state includes station, normalized solver controls, per-group slack weights and
condensing 15. Keep N40/Ts50ms/stages0:39/geometry/integrator/cost weights/tolerances.
All prior nonignored work committed as 48ba83cf; merge a9044252 includes remote
compiler commits and is pushed on refactor/reproducible-workflows-2026-12-06.
New branch feature/ocp-six-state-normalized-inputs starts from a9044252.

## Plan
Update configuration/schema, symbolic model and station-dependent constraints;
coordinate physical/solver input maps, cold guesses, ports, logging and MATLAB
runtime. Adapt new six-state replay boundaries without converting historical
recordings. Verify numeric derivatives, CasADi derivatives, OCP dimensions,
physical-cost equivalence, normalized bounds/guesses and per-row penalties.
Do not overwrite binaries, regenerate S-functions, edit SLX models or run campaigns.

## Decisions
Keep physical commands and external warmStart.u in N/Nm. Solver u, stored NLP
iterates and S-function controls are dimensionless. Explicitly divide at input
and multiply at output; no automatic detection/fallback. Station state is x(6),
not included in tracking cost. Preserve 19 stage parameters: p.s is a lookup
station only and is no longer used for obstacle separation. Archive old five-state
results unchanged; incompatible records/builds require their original branch.

## Progress
Baseline committed/pushed; new branch created; source migration and ten targeted checks completed.

## Discoveries
Remote branch had three nonconflicting compiler commits; merged without rewriting.
Station exclusion means W remains8x8 and We5x5 despite nx6. Stage-zero lam width
increases36->38 and pi width5N->6N; slacks remain5 per side per constrained stage.

## Outcomes
2026-12-31: ten tests in tests/test_ocp_guideline_alignment.m passed. Verified
six-state acados consistency (nx6/nu3/ny8/ny_e5), physical dynamics/cost equivalence,
normalized input Hessian81/81/3.6, station-dependent obstacles, cold station advance,
normalized port guesses, pi/lam widths, physical plant ordering, multiplier units,
raw normalized-output verification and explicit rejection of five-state inputs.
Core changed files pass checkcode; existing style warnings remain in build/cache
and CSV helpers. git diff --check passed. test_controller(bundle) was adapted but
not executed because a native solver rebuild was not authorized/performed.
No binaries, SLX files, raw recordings or historic scientific outputs were changed.
Hardware/model commissioning remains separate. The migration contract documents
six-state wiring, physical/dimensionless gains, converter commissioning and rebuilds.



## VEOS rebuild prerequisite correction, 2026-12-31
User's Windows library worker stopped before compilation: local.json omitted
cmake_executable and the assumed bundled executable was absent in this checkout.
Set the machine-local field to the existing CMake3.31.8 installation already used
with the sibling dependency checkout. Removed the worker's implicit bundled-path
selection; absent settings now name the exact profile field to fill. Verified
MATLAB/PowerShell resolve the same executable, CMake3.31.8 runs, and dSPACE GCC
reports x86_64-w64-mingw32/14.2.0. Negative missing-field check passed. No native
library/controller/application build was rerun as part of this prerequisite fix.
