# Six-state OCP with normalized solver inputs

Branch: `feature/ocp-six-state-normalized-inputs`. Authorized 2026-12-31.
Preserved baseline: `a9044252` on `refactor/reproducible-workflows-2026-12-06`
(pushed; includes local preservation commit `48ba83cf` and remote toolchain updates).

## Selected changes

| Setting | New source |
|---|---|
| Prediction state | `[e; psi; v_error; vy; yaw_rate; s]`, six states |
| Solver input | `[Fx/9000; Fy/9000; Mz/6000]`, dimensionless |
| Physical commands | `[Fx; Fy; Mz]`, N, N, Nm |
| Solver lower/upper input bounds | `[-1;-1;-1]` / `[0.5;1;1]` |
| Slack row order | `[vy; yaw_rate; road; obstacle1; obstacle2]` |
| Linear and quadratic slack weights | `[1e3;1e3;1e4;1e4;1e4]` |
| Condensing horizon | 15 |

Unchanged: N=40, Ts=0.05 s, RK4, constraint/slack stages0:39, no terminal
constraints, existing geometry, physical W8x8/We5x5, cap200, QP cap100 and all
four tolerances1e-6. This is the requested subset, not full V5 conformance.

## Equations and unit boundaries

Solver decisions are `u_tilde`; physical inputs are `u = input_scale .* u_tilde`.
vehicle_model performs this conversion before both vehicle_rhs and the nonlinear
least-squares output. Physical vehicle_rhs remains reusable by the plant.

`ds/dt = v_error + vr`. Obstacle expressions use x(6), not parameter slot2.
The 19-parameter layout stays fixed: p(2) is a path-lookup grid station, retained
for path preparation/metadata. It is not an obstacle-position decision variable.
The first five states and physical input deviations form the eight cost outputs;
station has no tracking penalty. Terminal cost uses only x(1:5).

`controller_step` and `initial_guess` accept physical warmStart.u. The solver
initialization divides by input_scale. Returned result.u_solver is dimensionless;
result.u and u_candidate are physical. Shifted public warm starts remain physical.
Captures store physical init_u separately from init_u_solver; full NLP iterates
are stored exactly as returned, in solver coordinates. Offline FirstInputs,
references and quality comparisons are physical; no double normalization occurs.
Input-bound multipliers are already per normalized input; activity metadata does
not multiply those multipliers by input_scale again. Existing costate sign policy
is retained (not part of this request).

## Simulink/VEOS/SCALEXIO commissioning before a new run

Existing binaries and SLX models have NOT been regenerated/edited. The previous
five-state binary cannot be used as this formulation. Rebuild the selected backend
explicitly after adapting its model connections; keep VEOS/SCALEXIO build roots
separate as before. No target deployment or timing claim is made by these tests.

1. Supply x0 as six values `[e;psi;v_error;vy;yaw_rate;s]` and six-row x_init.
2. For N40: x_init/xtraj width246; pi_init width240; stage-zero lam width38;
   packed lam width1052. Constraint/slack widths remain5/side/stage, 400 total.
3. Feed `format_simulink_inputs` physical warmStart.u: its u_init port is already
   normalized. Do not divide its output a second time.
4. Multiply generated u0 by `[9000;9000;6000]` before command hold/allocation.
   Reshape utraj to3x40 and multiply each row by the same scales before physical
   plots/commands. Keep a normalized copy for restoring the solver's stored iterate.
5. The ASM predictor assembles six launch-state values from five tracking
   measurements plus its explicit station measurement. Check all downstream
   buses/function declarations/delays for the new dimension and port widths.
6. Update/recommission acquisition and the readable converter for six-state,
   normalized-output recordings before collecting/replaying new target data.
   The legacy five-state converter is deliberately rejected by the new importer.

Historical five-state recordings/trials are not converted or overwritten. Use the
preserved baseline branch for reproducing their activity/reference calculations.
Saved presentation tables/plots remain historical evidence, not new-formulation data.
No fallback infers missing station, detects input units, or loads an old binary.

## Verification

`runtests('tests/test_ocp_guideline_alignment.m')` exercises configuration,
physical/normalized dynamics equivalence, station-dependent obstacle separation,
physical-cost equivalence, normalized input Hessian81/81/3.6, station's absence
from cost, cold station progression, port sizes, acados consistency, plant ordering,
input multiplier units, recorded-output unit verification and legacy rejection.
These are numeric/symbolic/consistency checks; no native compilation or solver
execution is performed. `test_controller(bundle)` was adapted for a future fresh
build but was not run against the old binary. Hardware timing and closed-loop
performance require new builds and new recorded experiments.
