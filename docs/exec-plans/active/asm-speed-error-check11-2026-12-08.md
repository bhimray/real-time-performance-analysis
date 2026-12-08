# ASM A3 speed-error correction and recorded check 11

## Scope and governing baseline
User explicitly requests correction of the adapter's Frenet-denominator speed error
to the A3 ASM formula vx*cos(theta)-vy*sin(theta)-vr. This is an authorized measurement
definition change, preserving five-state interfaces, road projection, heading wrap,
solver/controller model equations and all other baseline deviations. Relevant scope:
DEV-01/03, GAP-07. Nominal plant invariant and ASM conversion are separate checks.

## Plan and acceptance
1. Extract one reusable codegen-compatible SI formula and use it in the source adapter.
2. Map the verified recorded raw identities; reuse descriptorSignal with additive
   native clock/device provenance and require exact common clocks.
3. Reconstruct theta from psi+psi_pvr and compare the logged adapter output with the
   required definition. Report kind, explicit tolerance, coverage and errors. Do not
   invent low-speed flags or claim nominal invariant certification from ASM algebra.
4. Preserve nominal check behavior, central paths, progress, summary and raw data.
5. Run existing affected adapter tests plus small synthetic extraction/check tests
   and changed-file static checks only. No real analysis, MAT/plot production,
   solver calls, model edit, build or deployment.

## Progress
Implemented and focused validation completed on 2026-12-08; actual recorded comparison and future target rebuild remain outside this task.

## Discoveries
Recorded measurement.vx, x[1], x[2], x[3], node-0 psi_pvr and current target are on
Platform_3/X4 in inspected recordings. These are distinct from launch-state guesses.
Previous aliases were placeholders. Old adapter divided by 1-curvature*e; existing
curved-road test expected that implementation difference. Old data/target binaries
retain their historical computation and may fail the new conversion comparison.

## Decisions
ASM comparison uses the explicit engineering tolerance 1e-9 m/s, adjustable at the
entry; do not describe it as an assigned tolerance for ASM dynamics. Low-speed
exclusions remain specific to nominal-plant integration. Clock provenance fields
are additive; descriptor interpolation behavior is unchanged outside this check.
Only source files change; live/embedded models and target builds are untouched.

## Validation, recovery and outcomes
Affected adapter regression cases passed for straight/curved geometry and wrapped
heading; curvature no longer changes speed error at a fixed pose. Synthetic
in-memory tests passed for actual raw channel identities, psi+psi_pvr reconstruction,
unchanged sub-millisecond timestamps, same-device/clock enforcement, missing and
nonfinite signals, explicit mismatch detection, zero-speed inclusion without flags,
and retained nominal drift/exclusion behavior. Static analysis of the eleven changed
MATLAB files found two cleanup findings; both were corrected and the affected files
were checked again. No recording-derived computation, solver call, model edit,
scientific MAT/plot/report generation, build or deployment occurred.

The ASM flag metadata records that a flag is not required; it does not fabricate
observed availability or an all-false recorded flag. Native Device/XIndex and heading
reconstruction are retained in report provenance. The baseline register records
only this user-authorized source correction and preserves other deviations.

Original-byte backups and checked scoped writes protect unrelated work.
Restore only these touched files if needed; never reset the working tree. A future
target rebuild is separate from this task and historical data must stay unchanged.
