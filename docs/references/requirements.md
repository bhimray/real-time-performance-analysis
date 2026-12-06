# Requirements - Research Assignment, Bimlendra, Version 5

## Authority and use

The user designated [Bimlendra_assignment_v5.pdf](../Bimlendra_assignment_v5.pdf)
as the governing project assignment. This file is its complete, page-ordered
Markdown transcription for agent reading and reference. 

For assignment requirements, the original PDF governs if this transcription,
existing code, earlier plans, reports, or technical guides disagree. Record the
discrepancy and plan the affected work; do not silently change the assignment or
claim prior milestones satisfy Version 5. Explicit later user/PI clarifications
must be recorded with their date and scope. Operational access and authorization
remain governed by the current user request and applicable agent instructions.
Assignment directions to deliver or email do not themselves send messages.

- Source version: Version 5; 47 pages.
- Assignment period: November 16, 2026 through January 15, 2027.
- Transcription date: December 6, 2026.
- Source bytes: 825963.
- Source SHA256: `433e829443a53430f4edf39a4406d91469bc09f01d489065fe8e15acda3da270`.
- Traceability: source section labels and PDF page anchors are retained below.
- Notation: Unicode `ψ̃`, `H̃`, `λ̃`, `F̂`, and `d̂` restore visually checked
  tilde/hat glyphs that the PDF text extractor could not decode. Expressions remain
  in the source's physical/solver-unit conventions. Tables are converted to Markdown.
- Formatting: repeating page headers/footers are omitted; text is reflowed and
  line-wrapped identifiers rejoined. Parent bullets and sub-bullets appear as
  separate bullet paragraphs in source order; page boundaries are retained.
- Orientation values, provisional defaults, exclusions, failures, frozen-data
  rules, and self-checks remain assignment content. Orientation values are not targets.

## Working implementation policy - user decision, 2026-12-06

Continue with the current implementation as the working model reference until a
future requested change corrects its documented differences. Read the
[baseline and deviation register](implementation-baseline-and-deviations.md)
before relevant planning, implementation changes, or checks. Preserve the current
model by default; do not automatically migrate it to this assignment. Keep results
identified by their actual configuration and assess V5 conformance separately.
This is an explicit user policy overlay; it does not alter the PDF transcription below.

## Source navigation

| Source section | PDF pages |
| --- | --- |
| Part 0: objective, rules, deliveries | [2](#pdf-page-2)-[3](#pdf-page-3) |
| A1-A2: environment and acados API | [4](#pdf-page-4)-[6](#pdf-page-6) |
| A3: six-state prediction model and plant | [6](#pdf-page-6)-[7](#pdf-page-7) |
| A4: constraints and collision metric | [7](#pdf-page-7)-[8](#pdf-page-8) |
| A5: Member 1, scaling, online/reference solvers | [8](#pdf-page-8)-[10](#pdf-page-10) |
| A6: delayed application, usability, hold, failure tests | [10](#pdf-page-10)-[12](#pdf-page-12) |
| A7-A8: scenarios, cohorts, logging and schemas | [12](#pdf-page-12)-[14](#pdf-page-14) |
| A9.1-A9.12: labels, references, sensitivities, losses, timing | [15](#pdf-page-15)-[21](#pdf-page-21) |
| A10: campaign versions and freezes | [21](#pdf-page-21) |
| A11: members 2a, 2b, 3, 4 | [21](#pdf-page-21)-[25](#pdf-page-25) |
| A12-A14: fingerprints and PC/target timing harness | [25](#pdf-page-25)-[27](#pdf-page-27) |
| A15: ASM interface | [27](#pdf-page-27)-[28](#pdf-page-28) |
| A16: H-T/H-F state dependence | [28](#pdf-page-28)-[29](#pdf-page-29) |
| A17-A18: exclusions and orientation values | [29](#pdf-page-29)-[30](#pdf-page-30) |
| B0 and S3a: priorities, kickoff, pilot | [31](#pdf-page-31)-[32](#pdf-page-32) |
| S3b: offline tools and instrument certificate | [33](#pdf-page-33)-[34](#pdf-page-34) |
| S4: dataset, analysis, Gate A preparation | [34](#pdf-page-34)-[36](#pdf-page-36) |
| S5: coupling, fixed caps, ASM | [36](#pdf-page-36)-[39](#pdf-page-39) |
| S6: Gate A, sustained load, member 3, checkpoint | [39](#pdf-page-39)-[41](#pdf-page-41) |
| S7: prescribed-input loss study | [41](#pdf-page-41)-[43](#pdf-page-43) |
| S8a: signatures, footprint, members, evaluation | [44](#pdf-page-44)-[45](#pdf-page-45) |
| S8b: MicroAutoBox III, replay, results package | [45](#pdf-page-45)-[46](#pdf-page-46) |
| S9: reproducible handover | [46](#pdf-page-46)-[47](#pdf-page-47) |

## Editorial notes - not additional requirements

1. A8's run-header list refers to provisional conventions in "0.5" (page 13).
   The source's Part 0 lists only 0.1-0.4; the provisional conventions appear in
   0.3, item 6 (page 2). The source reference is retained below.
2. The PI rehearsals are November 27, December 18, and January 13 on page 3;
   the S3b self-check says November 25 on page 34. Both source statements are
   retained. Confirm the intended date before relying on it.
3. S3b check 13 explicitly uses the A9.1 equality test with both constants set to
   10^-6 (page 34); A9.1's general test uses 10^-9 (page 15). Preserve the stated
   check-specific values when planning; do not silently normalize them.
4. A11 ends page 23 with "Derivative estimator: Check Algebraic Derivative
   Estimation". The text available on that page supplies no explicit kernel
   formula. Page 24 specifies matching input-average weights and estimator tests.
   If an estimator definition is needed, verify the referenced material/attachments
   or obtain clarification; do not invent a kernel from that heading.
5. The assignment references `attachments/`. That directory's availability and
   content were not audited for this transcription. Referenced resources are
   requirements/dependencies, not evidence that they have been supplied.

---

## Complete assignment transcription

<a id="pdf-page-1"></a>

## PDF page 1

[View source page](../Bimlendra_assignment_v5.pdf#page=1)

Period: Monday, November 16, 2026 to Friday, January 15, 2027. It is self-contained. Everything you need is in this document and in the folder attachments/. However, you can feel free to reach out to clarify your questions.

Contents

- Part 0 — Read this first

- 0.1 Objective

- 0.2 How to read this document

- 0.3 Rules that hold in every block

- 0.4 Deliveries and reviews

- Part A — Reference sheet

- A1. Software and versions

- A2. acados MATLAB calls used in this plan

- A3. Vehicle model

- A4. Constraints, obstacles and the collision metric

- A5. Member 1 (NMPC) and the two solver configurations

- A6. Closed-loop timeline, usability and the hold rule

- A7. Scenario families F1–F4

- A8. Logging

- A9. References, labels and derived quantities

- A10. Campaign file and freezes

- A11. Members 2, 3 and 4

- A12. Fingerprint

- A13. Timing rules on the PC

- A14. dSPACE harness for the contention test (Gate A) and the sustained-load test (Gate B′)

- A15. ASM interface

- A16. Analysis of state dependence (H-T and H-F)

- A17. What is not part of this period

- A18. Orientation values

- Part B — Work blocks

- B0. Schedule and priorities

- S3a (Nov 16–20) — Model, closed loop and pilot

- S3b (Nov 23–27) — Offline tools, checks and the instrument certificate

- S4 (Nov 30–Dec 4) — Dataset v1, state dependence, Gate A preparation

- S5 (Dec 7–11) — Coupling, fixed-cap loops, ASM check

- S6 (Dec 14–18) — Gate A, sustained-load test, member 3, checkpoint

- S7 (Dec 21–25) — Loss study of prescribed inputs

- S8a (Dec 28–Jan 1) — Signatures, footprint, members 2b and 4, evaluation cohort

- S8b (Jan 4–8) — MicroAutoBox III, cross-platform replay, results package

- S9 (Jan 11–15) — Handover

---

<a id="pdf-page-2"></a>

## PDF page 2

[View source page](../Bimlendra_assignment_v5.pdf#page=2)

### Part 0 — Read this first

### 0.1 Objective

Produce reproducible evidence for a proposal by January 15.

- Every block answers a stated question.

- A documented negative or inconclusive answer is a valid deliverable.

- Never change a scenario, a threshold or a method to obtain a preferred answer.

Each block delivers code, configuration, raw logs, processed tables and figures, and a short conclusion that states the tested domain and its limits.

### 0.2 How to read this document

- Part A is the reference sheet: models, equations, parameters, definitions and rules. Blocks cite it by section number.

- Part B is the schedule: one block per week or two, each with a question, steps, deliverables and a self-check.

- Keep Part A open while you work on any block.

- A block name without a letter means both of its parts: S3 is S3a and S3b, S8 is S8a and S8b.

### 0.3 Rules that hold in every block

1. Start from what runs. At kickoff, record the commit that actually runs, the checks that pass and the inputs that are missing. Do not assume that an earlier week is complete.

2. Development and evaluation data. Tune and choose everything on development data. Evaluation data stay sealed until the analysis is frozen (A7, A10).

3. No fabricated values. A field holds a measured value or an explicit status. It never holds a made-up zero.

4. Keep failures. Failed solves and terminated runs stay in the dataset and in every denominator.

5. Frozen configuration. The campaign file (A10) records the configuration. A change after an evaluation creates a new dated version and needs unused evaluation data.

6. Provisional conventions. Six conventions are development defaults that the PI has not yet confirmed. Write "provisional" in every table and figure that depends on one of them.

- the canonical cold start (A9.4);

- the hardware warm-up and reset (A14);

- the thresholds used to read the sustained-load test (S6);

- the finite-difference sensitivity procedures (A9.8, A9.9);

- the F3 force box (A4);

- the analysis defaults of A16, until the PI confirms them.

7. Scope. A17 lists what is not part of this period.

8. Software. MATLAB/Simulink with the acados MATLAB interface.

---

<a id="pdf-page-3"></a>

## PDF page 3

[View source page](../Bimlendra_assignment_v5.pdf#page=3)

### 0.4 Deliveries and reviews

Send every delivery to the PI. Attach a one-page log: done, failed, blocked.

| Date | Delivery |
| --- | --- |
| Fri Nov 20 | Status at start, source manifest, API check, pilot report, throughput record |
| Fri Nov 27 | Instrument certificate and campaign file version 1 |
| Fri Dec 4 | Dataset v1 with labels and datacard, development H-T/H-F tables, state sweep, Gate A dry run |
| Fri Dec 11 | Coupling report, fixed-cap loops, ASM check |
| Fri Dec 18 | Gate A report, sustained-load report, member 3 with its checks, first proposal figures, list of open issues |
| Fri Dec 25 | Loss-study report |
| Fri Jan 1 | Member signatures and footprint, members 2b and 4, freeze manifest, evaluation tables |
| Fri Jan 8 | MicroAutoBox III results or blocker report, cross-platform memo, frozen figures with captions, INSTALL and HANDOVER drafts |
| Fri Jan 15 | Final package and handover |

PI rehearsals. On November 27, December 18 and January 13 the PI runs your scripts on his own machine for 30 minutes, following only your README. Keep every script runnable from a clean checkout.

---

<a id="pdf-page-4"></a>

## PDF page 4

[View source page](../Bimlendra_assignment_v5.pdf#page=4)

### Part A — Reference sheet

### A1. Software and versions

- MATLAB and Simulink. Record the exact release.

- acados with its MATLAB interface. Record tag and commit. A build from another commit is a different configuration and needs its own API and replay checks.

- The CasADi version shipped with acados, and the C compiler used by mex.

- Start MATLAB with -singleCompThread for every run whose numbers you report. Replay is bit-exact only at an equal thread count.

- dSPACE: ConfigurationDesk, ControlDesk, ModelDesk, ASM, and the SCALEXIO HCP P04 real-time system. Record release numbers.

- You already run acados on VEOS and on SCALEXIO HCP P04 and read task turnaround times. Reuse that build chain. Describe it in status\_at\_start.md: compiler, BLASFEO target, build flags.

- Every dataset and report carries a fingerprint (A12).

### A2. acados MATLAB calls used in this plan

These calls were checked against the v0.6.0 source. Run each once in block S3 , as soon as a solver exists that it applies to. Record whether it worked and the shape of what it returned. Correct any call that fails on your build before you depend on it.

| Purpose | Call / option | Notes |
| --- | --- | --- |
| Iteration cap at run time | solver.set('nlp\_solver\_max\_iter', cap) | cap must not exceed the code-generation value (200 here). There is no options\_set. Ignored by SQP\_RTI. |
| Solve and status | solver.solve(), then solver.get('status') | Status codes below. |
| Tolerances | ocp.solver\_options.nlp\_solver\_tol\_stat, \_tol\_eq, \_tol\_ineq, \_tol\_comp (code generation) | "All four tolerances" means these. |
| Iterations performed | solver.get('nlp\_iter') (same as 'sqp\_iter') | Outer SQP iterations. |
| QP iterations per SQP iteration | solver.get('qp\_iter\_all') | Inner QP work. Never call it ℓ. |
| Statistics table | S = solver.get('stat') | SQP: column 1 iteration, columns 2–5 stationarity / equality / inequality / complementarity residuals, column 6 QP status, column 7 QP iterations, column 8 step length. Row 1 is iteration 0, the initial guess. |
| Residual history | solver.get('res\_all') = S(:,2:5) | SQP only. |
| Final residuals | solver.get('residuals') (4×1) | There is no get('res\_stat'). |
| Residuals at a cap stop | ocp.solver\_options.eval\_residual\_at\_max\_iter = true (code generation) | Otherwise the last row belongs to the previous iterate. |

---

<a id="pdf-page-5"></a>

## PDF page 5

[View source page](../Bimlendra_assignment_v5.pdf#page=5)

| Purpose | Call / option | Notes |
| --- | --- | --- |
| Store all iterates | ocp.solver\_options.store\_iterates = true (code generation) | Then it = solver.get\_iterate(k), k = 0…nlp\_iter, fields x,u,pi,lam,sl,su. Or solver.get('u',0,k). SQP only. |
| Set an initial guess | solver.reset() first (it zeroes the iterate), then solver.set('x',X,i), 'u', 'pi', 'lam', 'sl', 'su' for every stage, or solver.set\_iterate(it) | solve() starts from the current iterate, which persists between calls. |
| Launch state | solver.set('constr\_x0', x\_launch) | Sets the lower and the upper stage-0 state bound to this vector. |
| Stage parameters | solver.set('p', p\_i, i), i = 0…N | One parameter vector per stage. |
| Stage reference | solver.set('cost\_y\_ref', yref\_i, i), i = 0…N−1 | The terminal reference is stage N. It is zero here. |
| Bounds of one stage | solver.set('constr\_lbx', v, i), 'constr\_ubx', 'constr\_lh', 'constr\_uh' | For bounds that change from job to job. Path constraints of stages 1…N−1 and of the terminal stage N are defined separately at code generation (… and …\_e fields). Define both. |
| Objective value | solver.get\_cost() | The objective at the current iterate, with the cost scaling in effect. |
| Deterministic replay | ocp.solver\_options.qp\_solver\_warm\_start = 0, ocp.solver\_options.nlp\_solver\_warm\_start\_first\_qp = false | Before every frozen re-solve: reset, then set the launch state, the stage data and the full iterate. |
| Timing | solver.get('time\_tot'), 'time\_lin', 'time\_qp\_solver\_call', 'time\_reg', 'time\_glob' | There is no 'time\_qp'. |
| Status codes | 0 success, 1 NaN, 2 max iterations, 3 min step, 4 QP failure, 5 ready, 6 unbounded, 7 timeout, 8 QP-scaling bounds, 9 infeasible | See A6 for how each is treated. |
| After a QP failure | status 4 | acados has then increased nlp\_iter without producing a new iterate. Use the iterates 0…nlp\_iter − 1 and drop the last row of stat. Always log column 6 of stat, the QP status of every iteration. |
| Timeout | ocp.solver\_options.timeout\_max\_time [s] (0 = off), ocp.solver\_options.timeout\_heuristic ∈ {ZERO, LAST, AVERAGE, MAX\_CALL, MAX\_OVERALL} | Code generation only. SQP only, not SQP\_RTI. Returns status 7 with the current iterate. It is checked between iterations, so a solve can overrun. Record the actual overrun. |
| Cost scaling | ocp.solver\_options.cost\_scaling = ones(N+1,1) | The default multiplies stage costs by the time step. |
| Stage-0 multipliers | l = solver.get('lam',0). Ordering: lower parts [lbu lbx lg lh lphi], then upper parts [ubu ubx ug uh uphi], then slack multipliers. All ≥ 0. ns0 is the number of slack variables at stage 0, which is 0 for member 1. nu = 3 counts the bounded inputs. With m = numel(l)/2 - ns0: lbu = l(1:nu), lbx = l(nu+(1:nx)), ubu = l(m+(1:nu)), ubx = l(m+nu+(1:nx)) | ∂J*/∂(launch state) = lbx − ubx. Confirm the sign once by finite differences (A9.8). |
| RTI | nlp\_solver\_type = 'SQP\_RTI'. Residuals only with rti\_log\_residuals = 1 | get\_iterate, res\_all, store\_iterates and the timeout are not available for SQP\_RTI. |

---

<a id="pdf-page-6"></a>

## PDF page 6

[View source page](../Bimlendra_assignment_v5.pdf#page=6)

| Purpose | Call / option | Notes |
| --- | --- | --- |
| Solver memory sizes (C) | config-&gt;memory\_calculate\_size(config, dims, opts, in) and config-&gt;workspace\_calculate\_size(config, dims, opts, in) | Solver-level totals in bytes. Get the four pointers with &lt;name&gt;\_acados\_get\_nlp\_config/\_dims/\_opts/\_in (capsule). Do not pass these pointers to ocp\_nlp\_memory\_calculate\_size. That function expects a different options struct. |

### A3. Vehicle model

Source: Z. Wang, J. Zha, J. Wang, "Autonomous Vehicle Trajectory Following: A Flatness Model Predictive Control Approach With Hardware-in-the-Loop Verification," IEEE Trans. Intelligent Transportation Systems 22(9):5613–5623, 2021, Section II. One change: the station s is a state. Reference path. The path is parameterized by its arc length s \[m\]. Along it:

- heading ψ\_p(s) \[rad\] and curvature κ\_p(s) = dψ\_p/ds \[1/m\];

- reference speed v\_r(s) \[m/s\];

- sideslip correction ψ\_pv(s) = −l\_r·κ\_p(s) + m·l\_f·v\_r(s)²·κ\_p(s) / (2·C\_y·(l\_f + l\_r)).

In families F1–F4 the curvature and the reference speed are constant along the path. So κ\_p = κ\_c, v\_r = v\_x0, ψ\_pv is a constant, and dκ\_p/ds = dv\_r/ds = dψ\_pv/ds = d²ψ\_pv/ds² = 0. States (6). x = (ẽ, ψ̃ , ṽ, v\_y, γ, s).

- ẽ \[m\]: signed lateral distance from the centre of gravity to the path, positive to the left.

- ψ̃ \[rad\]: heading error relative to the desired heading ψ\_p(s) + ψ\_pv(s).

- ṽ \[m/s\]: speed error along the path, ṽ = ds/dt − v\_r(s).

- v\_y \[m/s\]: lateral velocity at the centre of gravity, body frame.

- γ \[rad/s\]: yaw rate.

- s \[m\]: station.

Inputs (3). u = (F\_x, F\_y, M\_z): total longitudinal force \[N\], total lateral force \[N\] and total yaw moment \[N·m\] at the centre of gravity, body frame. Known signal. v\_x \[m/s\] is measured. It is not a state of the prediction model. It is held constant over the horizon at its value at the launch sample. Prediction model. With θ = ψ̃ + ψ\_pv(s):

- (A3.1) dẽ/dt = v\_x·sin θ + v\_y·cos θ

- (A3.2) dψ̃ /dt = γ − (κ\_p + dψ\_pv/ds)·(ṽ + v\_r)

- (A3.3) dṽ/dt = (F\_x/m)·cos θ − (F\_y/m)·sin θ + κ\_p·(ṽ + v\_r)·(dẽ/dt) − (dv\_r/ds)·(ṽ + v\_r)

- (A3.4) dv\_y/dt = F\_y/m − v\_x·γ

- (A3.5) dγ/dt = M\_z/I\_z

- (A3.7) ds/dt = ṽ + v\_r(s)

The station enters the problem only through the obstacle constraints. This is what makes braking effective against an obstacle.

---

<a id="pdf-page-7"></a>

## PDF page 7

[View source page](../Bimlendra_assignment_v5.pdf#page=7)

Plant. The same equations plus

- (A3.6) dv\_x/dt = F\_x/m + v\_y·γ,

integrated with fixed-step RK4 at 1 ms (50 substeps per control period, input held). Two low-speed rules:

- The plant never reverses. If v\_x ≤ 0 and F\_x/m + v\_y·γ &lt; 0, hold v\_x = 0.

- A run ends with the event stopped when v\_x ≤ 0.5 m/s. Stopped runs are kept and flagged.

The prediction model and the plant are identical on purpose, except that the plant integrates v\_x and uses a finer step. Measured effects then belong to the optimization and not to model mismatch. Plant invariant. The equations imply ṽ + v\_r = v\_x·cos θ − v\_y·sin θ, up to a constant: c = v\_x·cos θ − v\_y·sin θ − ṽ − v\_r is constant along every plant trajectory, for any input. Its initial value is not zero, because the runs start with ṽ = 0 and ψ̃₀ ≠ 0. Block S3 uses this as a test of the plant code. With a different plant (ASM), compute ṽ from the measured velocities as ṽ = v\_x·cos θ − v\_y·sin θ − v\_r. Parameters. m = 1723 kg, I\_z = 1960 kg·m², l\_f = 1.232 m, l\_r = 1.468 m, C\_y = 62 700 N/rad per tire, track width 1.539 m, wheel radius 0.31 m, g = 9.81 m/s².

### A4. Constraints, obstacles and the collision metric

State and path constraints act on stages 1…N. Hard input bounds act on every input, stages 0…N−1. The stage-0 state is fixed to the launch state.

- Stability envelope (soft). |v\_y| ≤ 0.02·μ·g·v\_x and |γ| ≤ 0.85·μ·g / max(v\_x, 2 m/s).

- Road bounds on ẽ (soft). Per family (A7).

- Input box (hard). F\_x ∈ \[−9000, 4500\] N, F\_y ∈ \[−9000, 9000\] N, M\_z ∈ \[−6000, 6000\] N·m.

- F3 force box (hard, provisional). In F3 additionally |F\_x| ≤ μ·m·g/√2 and |F\_y| ≤ μ·m·g/√2. That is 7171 N at μ = 0.6, the box inscribed in the friction circle.

- Friction use (logged, not a constraint). ρ\_f = ‖(F\_x, F\_y)‖ / (μ·m·g).

- Obstacles (soft). Each obstacle j is a region in path coordinates that contains both bodies: h\_j = ((ẽ\_i − e\_o,j)/a)² + ((s\_i − s\_o,j(t\_i))/b)² − 1 ≥ 0, with a = 2.83 m and b = 8.49 m. Use exactly these two numbers. These are the semi-axes of the smallest ellipse of this aspect ratio that contains the rectangle of summed half-widths 0.9 + 0.9 + 0.2 = 2.0 m and summed half-lengths 2.5 + 2.5 + 1.0 = 6.0 m. Each is multiplied by √2. s\_i is the station state at stage i.

- Obstacle prediction. The job launched at sample k knows the obstacle station s\_o, speed v\_o and deceleration a\_o ≤ 0 measured at t\_k. For a time τ after t\_k, with τ\_s = min(τ, v\_o/|a\_o|) when a\_o &lt; 0 and τ\_s = τ otherwise: s\_o(t\_k + τ) = s\_o(t\_k) + v\_o·τ\_s + ½·a\_o·τ\_s². Stage i of that job uses τ = (i + 1)·T\_s.

- Slack penalties. Obstacle and road rows: linear weight z = 10⁴ and quadratic weight Z = 10⁴. Envelope rows: z = Z = 10³.

- Row scales (used wherever a constraint value is called "scaled"). Road rows 1 m. v\_y row 1 m/s. γ row 0.5 rad/s. Obstacle rows 1. Input rows U\_scale (A9.1).

Collision metric (evaluation only, never a constraint).

1. Each body is a rectangle 1.8 m wide and 5.0 m long.

---

<a id="pdf-page-8"></a>

## PDF page 8

[View source page](../Bimlendra_assignment_v5.pdf#page=8)

2. Cartesian poses. Let ψ\_p(s) be the path heading and (x\_r(s), y\_r(s)) the path point at station s.

- Straight road: ψ\_p = 0, x\_r = s, y\_r = 0.

- Constant curvature κ\_c: ψ\_p = κ\_c·s, x\_r = sin(κ\_c·s)/κ\_c, y\_r = (1 − cos(κ\_c·s))/κ\_c.

- A body at station s with lateral offset e and heading offset θ has centre (x\_r(s) − e·sin ψ\_p(s), y\_r(s) + e·cos ψ\_p(s)) and heading ψ\_p(s) + θ.

- Ego: e = ẽ and θ = ψ̃ + ψ\_pv(s), the same angle θ as in A3.

- Obstacles: e = e\_o and θ = 0.

- Each rectangle is centred at that point. This is a declared approximation, because the centre of gravity is not the geometric centre.

3. Overlap test at every plant step (1 ms): separating-axis test on the four edge normals of the two rectangles. On each axis, o = min(max₁, max₂) − max(min₁, min₂), where min and max are the projections of the corners.

- The rectangles overlap when o &gt; 0 on all four axes. The penetration depth is the smallest o.

- Otherwise the clearance is the largest value of −o over the axes. It is a lower bound on the true distance.

4. A collision is an overlap of the ego rectangle with an obstacle rectangle. It ends the run. Save the corner coordinates, the time and the penetration depth.

5. Also log two secondary flags: overlap of path-aligned rectangles (θ = 0 for the ego too), and the old test: in path coordinates, ((ẽ − e\_o)/0.9)² + ((s − s\_o)/2.5)² &lt; 1 for the ego centre.

Limits to state in reports:

- The obstacle region is a planning surrogate in path coordinates. It does not guarantee separation at every relative heading.

- The model's station equation omits the factor 1/(1 − κ\_p·ẽ). The pose mapped from the states therefore drifts from rigid-body motion. Orientation value: at most 0.5 m over 8 s on the curved roads.

- A collision under soft constraints is an outcome to report. It is not by itself proof of a broken instrument.

### A5. Member 1 (NMPC) and the two solver configurations

Formulation.

- T\_s = 0.05 s and N = 60, a 3.0 -s preview. Explicit RK4, one step per interval.

- Stage output y = (ẽ, ψ̃ , ṽ, v\_y, γ, F\_x, F\_y, M\_z). Reference y\_ref = (0, 0, 0, 0, 0, F\_x^r, F\_y^r, M\_z^r).

- Cost J = Σ\_{ i=0}^{N−1} ½‖y\_i − y\_ref,i‖²\_W + ½‖(ẽ, ψ̃ , ṽ, v\_y, γ)\_N‖²\_{W\_e} + slack penalties.

- W = diag(20, 50, 2, 0.1, 0.1, 10⁻⁶, 10⁻⁶, 10⁻⁷). W\_e = 10·diag(20, 50, 2, 0.1, 0.1).

- The station is not in the cost.

- cost\_scaling = ones(N+1,1): the weights apply per stage and are not multiplied by the time step.

- No additional terminal constraint. The path rows of A4 and their slack penalties also act at stage N.

Scaled inputs inside the solver. The input weights are tiny in physical units: the curvature of the cost with respect to a force in newtons is 10⁻⁶. The MIRROR and PROJECT regularizations of acados act on the Hessian block of each stage. Both raise every eigenvalue between 0 and reg\_epsilon (default 10⁻⁴) to reg\_epsilon. PROJECT also raises every negative eigenvalue to reg\_epsilon. MIRROR replaces a negative eigenvalue by its

---

<a id="pdf-page-9"></a>

## PDF page 9

[View source page](../Bimlendra_assignment_v5.pdf#page=9)

absolute value. A Levenberg–Marquardt term is added to the diagonal as it is. With inputs in newtons the solver would take steps that are 100 to 1000 times too short. Therefore:

- The decision variables of the OCP are the scaled inputs ũ = D\_U⁻¹·u, with D\_U = diag(9000, 9000, 6000) (A9.1). Inside the model, compute u = D\_U·ũ and use u in the dynamics and in the output y.

- W stays as written above, on y in physical units. The Hessian with respect to ũ then has the entries 81, 81 and 3.6 from the input weights.

- The input bounds become bounds on ũ: \[−1, 0.5\], \[−1, 1\] and \[−1, 1\]. The F3 force box becomes ±7171/9000 on the first two.

- Convert at the interface: initial guesses and iterates of ũ are divided by D\_U on the way in, and returned plans are multiplied by D\_U on the way out. The stage reference cost\_y\_ref stays in physical units, because y is in physical units. Everything in this document is stated in physical units.

- Multipliers of input bounds are returned per unit of ũ.

- Iterates are stored in solver units.

- The same rule holds for every member: scale each force or moment decision variable by its entry of U\_scale.

Feedforward references. They are the inputs that keep the vehicle on the path at the reference speed:

- F\_x^r = m·\[cos ψ\_pv·(dv\_r/ds)·v\_r + sin ψ\_pv·κ\_p·v\_r²\]

- F\_y^r = m·\[cos ψ\_pv·κ\_p·v\_r² − sin ψ\_pv·(dv\_r/ds)·v\_r\]

- M\_z^r = I\_z·\[(dκ\_p/ds + d²ψ\_pv/ds²)·v\_r² + (κ\_p + dψ\_pv/ds)·(dv\_r/ds)·v\_r\]

In F1–F4 this gives F\_x^r = m·sin ψ\_pv·κ\_c·v\_r², F\_y^r = m·cos ψ\_pv·κ\_c·v\_r² and M\_z^r = 0. On a straight road all three are zero. Online configuration.

- nlp\_solver\_type = 'SQP', hessian\_approx = 'GAUSS\_NEWTON'.

- regularize\_method = 'CONVEXIFY'. Check 13 of block S3 compares it with 'NO\_REGULARIZE'. If the two differ, use 'NO\_REGULARIZE' and say so in the certificate.

- levenberg\_marquardt = 0. Set it to 10⁻⁴ only if more than 1 % of the pilot solves end with a QP failure (status 4). Record that in the certificate.

- globalization = 'FIXED\_STEP' (full steps).

- qp\_solver = 'PARTIAL\_CONDENSING\_HPIPM', qp\_solver\_cond\_N = 15, qp\_solver\_iter\_max = 100.

- nlp\_solver\_max\_iter = 200 at code generation. All four tolerances 10⁻⁶.

- eval\_residual\_at\_max\_iter = true, store\_iterates = true.

- qp\_solver\_warm\_start = 0, nlp\_solver\_warm\_start\_first\_qp = false.

A full Gauss–Newton step can cycle between two points near an active obstacle row. Orientation value: 2– 3 % of solves reached the cap. Keep those solves. Their labels can be exact, lower-bound or unresolved (A9.5). Freeze the configuration after the checks of block S3 . Do not change it to remove inconvenient outcomes. Reference configuration (offline only).

- The same OCP.

- hessian\_approx = 'EXACT' with exact\_hess\_cost = exact\_hess\_dyn = exact\_hess\_constr = 1.

---

<a id="pdf-page-10"></a>

## PDF page 10

[View source page](../Bimlendra_assignment_v5.pdf#page=10)

- Every option that is not listed here is the same as in the online configuration: solver type, QP solver, condensing, QP warm-start flags.

- reg\_epsilon = 1e-8. regularize\_method is 'MIRROR' or 'PROJECT'. Generate both variants. The reference-coverage check of block S3 chooses the one that resolves more references. If they tie, it chooses the one with fewer iterations. Write the choice into the campaign file.

- globalization = 'MERIT\_BACKTRACKING'. Fallback: 'FUNNEL\_L1PEN\_LINESEARCH'.

- nlp\_solver\_max\_iter = 500. All four tolerances 10⁻¹⁰. eval\_residual\_at\_max\_iter = true.

- A QP that did not reach its tolerance shows as a nonzero QP status in column 6 of the stat table. If this happens in more than 1 % of the reference iterations: hpipm\_mode = 'ROBUST', then qp\_solver\_iter\_max = 200.

- Expected speed. An active obstacle row makes the exact Hessian of its stage indefinite, because the obstacle region is not convex. The regularization then changes the Hessian, and the solver converges linearly instead of quadratically. From a converged online result, expect 2 to 5 iterations when no obstacle row is active before the terminal stage, and 10 to 100 iterations otherwise. Block S3 checks both cases.

Outcome of a reference solve. Classify it by the largest of its four final residuals (solver.get('residuals')):

- resolved: at most 10⁻¹⁰.

- ref\_loose: above 10⁻¹⁰ and at most 10⁻⁸. Accepted with this flag.

- unresolved: above 10⁻⁸. The record stays in the dataset with this label.

Members 2–4 are defined in A11.

### A6. Closed-loop timeline, usability and the hold rule

The result of a solve is applied at the next sample. Ideal timing is assumed: every solve finishes within its period. At each sample k (t\_k = k·T\_s):

1. Read x(k), v\_x(k) and the obstacle states.

2. Choose the applied input u(k).

- If the job launched at k−1 returned a usable result, u(k) is its first input.

- Otherwise u(k) = u(k−1), the input actually applied at the previous sample. This is the hold rule .

- At k = 0, u(0) is the declared initial input: the feedforward reference at the initial station ( A5). Write it in the run header. Check that it is finite and inside the input box.

3. Apply u(k) to the plant over \[t\_k, t\_{k+1}).

4. Launch the job of sample k.

- Launch state x\_{k+1|k}: one step of the prediction model (A3, RK4 over T\_s) from x(k) with u(k) and v\_x(k), including the station.

- Frozen speed of the job: v\_x(k).

- Stage i of the job refers to the time t\_{k+1} + i·T\_s.

- Initial guess shift(z): take the last usable iterate z. Shift it by the number of samples elapsed since its base. Set the stage- 0 state to the launch state. Whenever no usable iterate exists (at k = 0, or after failures from the start), use the canonical cold start (A9.4).

---

<a id="pdf-page-11"></a>

## PDF page 11

[View source page](../Bimlendra_assignment_v5.pdf#page=11)

- Shift by one sample, block by block. The layouts of lam, sl and su differ between stage 0, the stages 1…N−1 and stage N.

- States: stages 0…N−1 take the old stages 1…N. Stage N keeps its old value.

- Inputs and pi: positions 0…N−2 take the old positions 1…N−1. The last position keeps its old value.

- lam, sl, su: stages 1…N−2 take the old stages 2…N−1. Stages N−1 and N keep their old values.

- Stage 0: the multipliers of the input bounds take the values of the old stage 1. The multipliers of the stage- 0 state bounds keep their old values.

- A shift by several samples applies this rule repeatedly.

- The first inputs of the Gauss–Newton iterates do not depend on the multipliers of the guess. The residual of iterate 0 does. Keep the rule fixed and name it in the run header.

5. Check usability of the returned result (below).

- A usable result becomes the stored iterate, with base k.

- An unusable result does not replace the stored iterate.

Status mapping.

| Raw status | Normalized reason | Failure? |
| --- | --- | --- |
| 0 | converged | no |
| 2 | cap | no |
| 3 | min\_step | no |
| 7 | timeout | no |
| 1, 4, 6, 8, 9 | numerical\_failure | yes |
| 5 or any other value | unmapped | yes |
| solver not called | not\_created | yes |

A result is usable when all of these hold.

- A candidate for this call exists: the solver was called and returned an iterate.

- Every element of the plan is finite.

- Every input of the plan lies in the hard input box within 10⁻⁶·U\_scale. In F3 the box includes the force box. For a member without a hard input box (member 3), check its first input against the box of A4 .

- The normalized reason is not a failure.

A cap, min\_step or timeout stop is usable only when the other checks pass. A raw status alone never decides. Log at every sample: the raw status, the normalized reason, the result of each check, the input source (usable / held / initial), the failure reason, the first affected sample, and a post-failure flag that stays on from that sample to the end of the run, even after usable solves resume. Keep the diagnostics of the last call separate from the record of the last usable iterate. Failure tests. Implement a test hook in the wrapper that can override the returned status and plan of chosen calls. Use it to run these nine cases in block S3 :

1. QP failure (status 4).

---

<a id="pdf-page-12"></a>

## PDF page 12

[View source page](../Bimlendra_assignment_v5.pdf#page=12)

2. Cap stop with a valid plan. Expected: usable.

3. Timeout with a valid plan. Expected: usable. Record the overrun.

4. Cap or timeout stop with a NaN in the plan. Expected: unusable.

5. Cap or timeout stop with an input outside the box. Expected: unusable.

6. Solver not called. Expected: not\_created, unusable.

7. Failure at the first call (k = 0). Expected: the declared initial input continues.

8. Consecutive failures of the jobs launched at k = 40, 41, 42. Expected: the inputs applied at 41, 42 and 43 equal u(40). The job launched at 43 warm-starts from the job launched at 39, shifted by four stages. Normal application resumes at 44 if the job launched at 43 is usable.

9. An unmapped status value. Expected: unusable.

### A7. Scenario families F1–F4

Common to all families.

- Lane width 3.75 m. The reference path is the centre line of the ego lane.

- Ego start: s = 0, ẽ ₀ ~ U\[−0.3, 0.3\] m, ψ̃₀ ~ U\[−2°, 2°\], v\_x0 ~ U\[20, 30\] m/s, v\_y = γ = ṽ = 0.

- v\_r(s) ≡ v\_x0.

- Lead vehicle (obstacle 1) in the ego lane: e\_o,1 = 0. Gap d₀ ~ U\[25, 45\] m, centre to centre. Initial speed v\_x0. It decelerates at a\_lead from t = 1.0 s until it stops.

- Target vehicle (obstacle 2) in the left lane: e\_o,2 = +3.75 m. Constant speed v\_t ~ U\[v\_x0 − 10, v\_x0 − 3\] m/s. Gap d\_t = s\_o,2(0) − s(0), centre to centre. It is positive when the target starts ahead of the ego.

- The road bounds are bounds on the centre of gravity. They are planning bounds, not lane markings.

| Family | Road | μ | Road bounds on ẽ | a\_lead | d\_t | Instances |
| --- | --- | --- | --- | --- | --- | --- |
| F1 | straight | 0.9 | [−1.75, 5.25] m | U[−6, −3] m/s² | U[15, 40] m | 300 |
| F2 | κ\_c drawn from {±1/600, ±1/400, ±1/300} 1/m | 0.9 | [−1.75, 5.25] m | U[−6, −3] | U[15, 40] m | 300 |
| F3 | straight | 0.6 | [−1.75, 5.25] m | U[−4, −2] | U[15, 40] m | 300 |
| F4 | straight, left lane blocked | 0.9 | [−1.75, 1.75] m | U[−6, −3] | U[−5, 5] m | 300 |

- Seeds. Instance i of family F uses rng(1000\*F + i, 'twister'). Draw in this order: ẽ ₀, ψ̃₀, v\_x0, d₀, a\_lead, v\_t, d\_t, κ\_c. A draw from U\[a, b\] is a + (b − a)\*rand. κ\_c is drawn in every family as list(randi(6)) from the list (+1/600, −1/600, +1/400, −1/400, +1/300, −1/300), and used only in F2. Record every draw.

- Label samples. The samples k = 1, 9, 17, …, 153 of a run. That is 20 per complete run. A record is one label sample of one run. Labels are computed for records only.

- Run end. 8.0 s (160 samples). Earlier at a collision, a stop, or a run-off (|ẽ| &gt; 6 m). Terminated runs are kept and flagged.

- What the scene can change. The lead starts to brake at t = 1.0 s. A job launched before that time predicts a lead at constant speed. That is the only change of scene data in these families.

---

<a id="pdf-page-13"></a>

## PDF page 13

[View source page](../Bimlendra_assignment_v5.pdf#page=13)

- Meaning of F3. The plant has no tire model. In F3, μ = 0.6 limits the commanded forces, the stability envelope and the lead's braking. Write F3 as a reduced force -envelope family in every report. Tire saturation itself appears only in the ASM check (block S5 ).

Splits and cohorts.

| Set | Instance IDs per family | Use |
| --- | --- | --- |
| Training | 1–150 | fitting, tuning |
| Calibration | 151–200 | development checks of fitted quantities |
| Evaluation | 201–220 | one frozen analysis, in block S8 |
| Reserved | 221–300 | not generated in this period |

- Training and calibration together are the development set .

- First batch: training IDs 1–20 and calibration IDs 151–160 of each family (120 runs).

- Expansion: the remaining development IDs, in ten rounds. Round r adds training IDs 21 + 13·(r − 1) to 20 + 13·r and calibration IDs 161 + 4·(r − 1) to 160 + 4·r of every family. Start it unattended once v1\_process.m has run on the first batch without errors. Run as many rounds as fit into 24 machine-hours by the measured throughput (S3). Record what you ran.

- Choose records by fixed IDs or by a seeded draw. Never choose them by outcome.

- The evaluation cohort is generated and analysed only after the freeze (A10). Its files go to a separate folder with a SHA-256 manifest.

- With 20 evaluation trajectories per family, no claim about 99 % of trajectories is possible. Say so where relevant.

### A8. Logging

Store one MAT file per run (struct arrays indexed by sample) and a CSV of the scalar fields. Run header.

- Family, instance, split and all draws.

- Hashes of the model and configuration files.

- How the stage data are built (obstacle prediction rule, path signals).

- Declared initial input. Version of the initial-guess rule.

- Diagnostic residual scales and the actual tolerance vectors.

- Solver options of every configuration used. acados tag and commit.

- The status mapping of A6 .

- Which provisional conventions (0.5) the run depends on.

- Fingerprint (A12).

Per sample.

| Field | Content |
| --- | --- |
| k, t | sample index, time |
| x (6), vx, obstacle states | measured state with station, speed, obstacle stations, speeds, decelerations |
| x\_launch (6) | x\_{k+1\|k} |

---

<a id="pdf-page-14"></a>

## PDF page 14

[View source page](../Bimlendra_assignment_v5.pdf#page=14)

| Field | Content |
| --- | --- |
| replay record | stage parameters, stage references and stage bounds of all stages. Full initial guess (x,u,pi,lam,sl,su of all stages). Member. Commanded cap. Time limit (0 = none) |
| cap, nlp\_iter, qp\_iter\_all | commanded cap, executed outer iterations, inner QP iterations |
| status\_raw, term\_reason | raw status and normalized reason (A6) |
| cand\_exists, finite\_ok, box\_ok, usable, fail\_reason | results of the usability checks |
| stat | the full statistics table. It gives the residuals for iterations 0…ℓ |
| r\_diag, r\_stop | per-iteration residual diagnostics (A9.7) |
| time\_tot and its components, t\_step | solver time. tic/toc of the whole controller step |
| u\_ret (3) | first input of the returned plan, u\_{k+1\|k} |
| u\_applied (3), u\_source | applied input and its source |
| cost, slack\_max per group | objective. Largest slack of each constraint group |
| act | activity state of every constraint row at the returned iterate (A9.8) |
| z\_stored, k\_base | the stored (last usable) iterate and its base |
| post\_failure | persistent flag (A6) |
| dx, age | δx\_k (A9.10) and the age of the plan that predicted sample k |
| lam0 | costate at the launch state (A2) |
| clear\_min, pen\_depth, coll\_flags, rho\_f | collision metric and friction use (A4) |

Label table. One row per labelled record and start (warm or cold). Write it as CSV with exactly these columns, so that any analysis script can read it:

family, instance, split, k, t, start, status\_online, n\_iter\_online, converged\_online, ref\_status, ref\_route, refine\_moved, branch, eps\_kind, l\_needed, l\_needed\_status, l\_needed\_plus, l\_needed\_plus\_status, no\_hit\_reason, no\_hit\_reason\_plus, basin\_flag, side\_1, side\_2, branch\_id, weakly\_active, J\_ref, uref\_1, uref\_2, uref\_3, eps\_0, …, eps\_60, rdiag\_0, …, rdiag\_60, obs\_0, …, obs\_60

obs\_j is the obstacle state of iterate j (A9.8): 0 inactive, 1 at\_bound, 2 violated. Compute it while the iterates are in memory. Entries beyond the last executed iterate are NaN. All terms are defined in A9 . Descriptor table. One row per labelled record, with the columns of A16. Same key columns ( family, instance, k). Descriptor column list. A JSON file descriptor\_columns.json names the columns of each descriptor set of A16 and the column that counts the obstacle rows not inactive in the last usable solve. Analysis scripts take the column names from this file. Dataset files.

- instance\_library\_v1.mat: every generated instance with its family, ID, split and draws.

- v1\_datacard.md: what the dataset contains. Families, IDs that were run, number of runs and records, terminated runs, label status counts, the campaign file version, the fingerprint and the date.

---

<a id="pdf-page-15"></a>

## PDF page 15

[View source page](../Bimlendra_assignment_v5.pdf#page=15)

### A9. References, labels and derived quantities

### A9.1 Scales, tolerances and uncertainty

- Scales. X\_scale = (1, 0.1, 5, 1, 0.5, 10) for (ẽ, ψ̃ , ṽ, v\_y, γ, s). U\_scale = (9000, 9000, 6000). D\_U = diag(U\_scale). These are fixed comparison scales for every family and member. They are not the half-ranges of the input box.

- Norms. ‖·‖ is the Euclidean norm, unless stated otherwise.

- Equality test. Two scaled quantities a and b are equal when |a − b| ≤ 10⁻⁹ + 10⁻⁹·max(|a|, |b|). Replay and prefix checks use this test, element by element. States are divided by X\_scale. Inputs are compared as stored, in solver units ũ. Multipliers and slacks are compared as stored.

- Algebraic round trips (coordinate maps, allocation reconstruction) use 10⁻⁸.

- Cross-platform differences are reported. They are not required to pass a test.

- Uncertainty. For any summary over records of several trajectories: paired bootstrap over trajectories, 2000 resamples, 95 % percentile interval. With n trajectories, draw rng(20261116,'twister'); idx = randi(n, n, 2000);. Column b of idx is resample b. The interval runs from the 50th smallest to the 1950th smallest of the 2000 values. Store the seed and the resample count with the result.

- Quantile convention. Unless stated otherwise, the p-quantile of n values is the ⌈p·n⌉-th smallest value. No interpolation.

### A9.2 Reference solutions

refine(z) means: run the reference configuration (A5) starting from the full iterate z. Stage data of offline solves. Every offline solve of a record keeps the record's stage parameters, stage references and bounds: replays, online runs from another start, refine, references from the start, and the perturbed problems of A9.8 . Only the launch state changes, and only where a step says so. For one record and one start (the logged warm start, or the canonical cold start):

1. Online run. Run the online configuration from the start with cap 200 and stored iterates. It gives the status, the iterates 0…L and their first inputs u\_0…u\_L. Set converged\_online = true when the status is 0.

2. If it converged: compute R = refine(last iterate). If R is resolved and its first input differs from u\_L by at most 10⁻⁴ (scaled), R is the reference. Set ref\_route = online\_refined and branch = same. If the difference is larger, set the flag refine\_moved and go to step 3.

3. Otherwise (cap, min\_step, failure, or refine\_moved): run the reference configuration from the same start. If it is resolved, call it R and check it by continuation: compute R2 = refine(last online iterate), if that iterate is finite.

- If R2 is resolved and its first input equals that of R within 10⁻⁶ (scaled): branch = by\_continuation.

- Otherwise: branch = not\_established.

- In both cases R is the reference and ref\_route = from\_start.

4. If nothing resolves: ref\_status = unresolved.

Details:

- A ref\_loose result counts as resolved in steps 2 and 3. Keep its flag.

---

<a id="pdf-page-16"></a>

## PDF page 16

[View source page](../Bimlendra_assignment_v5.pdf#page=16)

- The fallback route of A5 is chosen once, in the reference-coverage check of block S3 . Write it into the campaign file. It is not chosen per record.

- A scaled multiplier is the multiplier times the row scale of A4 . Multipliers of input rows are used as returned, because the solver inputs are already scaled.

- If the solve from the start is unresolved in step 3 but R2 = refine(last online iterate) is resolved, R2 is the reference, with ref\_route = online\_refined and branch = same.

- If R is not resolved in step 2, go to step 3.

- refine\_moved is a column of the label table.

Store with every reference:

- its residuals, objective J\_ref, first input and passing sides (A9.6);

- the solver options and fallback route that produced it;

- the number of rows at their bound, the smallest scaled multiplier among those rows, and the smallest scaled margin among inactive rows;

- weakly\_active = true when a row at its bound has a scaled multiplier below 10⁻⁶·max(1, J\_ref).

Orientation values: the online solver converged in 97–99 % of warm starts and 86–94 % of cold starts. Where both solvers converged from the same start, their first inputs agreed within 3·10⁻⁷. A cap-200 result is called cap200 . It is called converged only when converged\_online = true.

### A9.3 Quality quantities

All are distances in the D\_U-scaled input norm. None of them is a cost.

- ε\_inst(ℓ) = ‖D\_U⁻¹(u\_ℓ − u\_ref)‖ for the warm start, where u\_ℓ is the first input of online iterate ℓ. This name is allowed only when branch is same or by\_continuation. It is then the truncation error relative to the solution this solver converges to from this start.

- ε\_external(ℓ): the same distance when branch = not\_established. Report it separately. Do not call it a truncation error.

- ε\_ref(ℓ): the same quantity for member 1 from the canonical cold start. Provisional.

- ε\_cold,m(ℓ): for another member m, its distance to its own cold reference.

- ε\_cross(m; ℓ) = ‖D\_U⁻¹(u\_m,ℓ − u\_ref,cold)‖, where u\_ref,cold is member 1's cold reference on the same launch state and scene. This is the primary quantity that compares members.

- ε\_cross,warm(m; ℓ): the same distance to member 1's warm reference on the same record. Secondary.

- Where warm and cold branches of member 1 differ (basin\_flag), ε\_cross measures the choice of branch and not the formulation. Report every table of ε\_cross separately for flagged and unflagged records.

- ε̄ \_m: ε\_cross of member m's verified converged result. Never infer it from a cap stop.

eps\_kind in the label table is inst or external, by the branch rule, for warm and cold rows alike. The column start tells which start a row belongs to. In timing quantities, ℓ denotes the number of executed iterations, nlp\_iter.

---

<a id="pdf-page-17"></a>

## PDF page 17

[View source page](../Bimlendra_assignment_v5.pdf#page=17)

### A9.4 Canonical cold start (provisional)

- Every stage state equals the launch state, with the station advanced at the launch speed: s\_i = s\_0 + i·T\_s·(ṽ + v\_r).

- Every input equals the feedforward reference.

- Multipliers and slacks are zero.

Store the exact vectors. Holding the station fixed instead makes the first QP fail often.

### A9.5 Hitting counts

- Target ε\_target = 0.01.

- Observe iterates 0 to min(L, 60) of the online run of A9.2.

- Primary count ℓ\_needed: the first iterate in {0, 1, …, 60} with ε ≤ 0.01. Iterate 0 is the first input of the initial guess, evaluated offline. It never means a solver call with cap 0.

- Secondary count ℓ⁺\_needed: the first iterate in {1, …, 60} with ε ≤ 0.01.

- Status of each count:

- exact: the reference is valid, every earlier iterate was observed, and the hit was observed;

- lower\_bound: no hit through the last observed iterate. Store that iterate index as the bound;

- unresolved: missing initial iterate, unresolved reference, or unusable content.

- no\_hit\_reason for a lower bound: limit60 (60 iterates observed, no hit), stopped\_converged (the online solver stopped earlier without a hit), stopped\_min\_step, stopped\_failed.

- If the online run stops converged at iterate 0 and ε(0) ≤ 0.01, set ℓ⁺\_needed = 1 with status exact. A forced first iteration would return the same point.

- A solve that reached the cap can still have an exact count, when the hit came earlier.

- Later iterates can be worse than the first hit. They do not erase it. Report the quality of the returned iterate separately.

- For a lower bound, the count column holds the bound, and no\_hit\_reason or no\_hit\_reason\_plus holds the reason for that count.

- Never invent a finite count.

### A9.6 Basin record

Compare the warm reference and the cold reference of the same record.

- Passing side of a plan for obstacle j: find the first stage i with s\_i ≥ s\_o,j(t\_i). The side is +1 if ẽ \_i &gt; e\_o,j (left), −1 otherwise. It is 0 if no stage reaches the obstacle within the horizon.

- branch\_id: the string made of side\_1, side\_2 and the list of row indices that are not inactive (A9.8).

- basin\_flag = true when any of these holds:

- the two first inputs differ by more than 0.05 (scaled);

- a passing side differs;

- |J\_warm − J\_cold| &gt; 0.01·max(|J\_warm|, |J\_cold|).

If one of the two references is unresolved, basin\_flag is NaN. Count these records separately. Flagged records stay in every table and in every fit that uses one start only: rate fits, H-T and H-F. Every table reports the flagged share. A comparison of warm and cold quantities of the same record is reported

---

<a id="pdf-page-18"></a>

## PDF page 18

[View source page](../Bimlendra_assignment_v5.pdf#page=18)

separately for flagged and unflagged records. Orientation value: 22–40 % of records are flagged, most often in F4.

### A9.7 Residual diagnostics

- Store the four raw residual components ρ\_i of every iteration (from stat).

- Diagnostic residual: r\_diag,j = max\_i ρ\_i,j / s\_i with fixed scales s = (1, 1, 1, 1).

- Stopping residual: r\_stop,j = max\_i ρ\_i,j / tol\_i.

- Changing a stopping tolerance never changes s.

- Mapping check (S3). On 20 development records, confirm from the statistics table that the online solver returns status 0 at the first iterate with r\_stop ≤ 1 and not earlier. Then freeze s in the campaign file.

### A9.8 Activity states, costate and solution sensitivity

Activity state of a row at a solution. Let g be the scaled margin of the row: positive when the row is satisfied, zero at its bound, negative when it is violated.

- violated: g &lt; −10⁻⁴, or its slack exceeds 10⁻⁶.

- at\_bound: |g| ≤ 10⁻⁴ and its slack is at most 10⁻⁶.

- inactive: g &gt; 10⁻⁴ and its slack is at most 10⁻⁶.

Two solutions have the same active set when every row has the same state in both. Obstacle state of an iterate or solution. Each obstacle has one row at every stage 1…N. The obstacle state is the worst state over all these rows, in the order violated &gt; at\_bound &gt; inactive. "An obstacle row is not inactive" means that this worst state is at\_bound or violated. Costate check. On 10 development records where perturbations keep the active set, compare the costate g\_lam of the reference solution R (lbx − ubx of its stage-0 multipliers, A2) with the central finite differences g\_fd of J\_ref with respect to the launch state. Step h\_j = 10⁻³·X\_scale,j. Each perturbed problem is solved with refine() started from the base reference. Expect ‖g\_fd − g\_lam‖ / ‖g\_fd‖ below 10⁻³. Fix the sign convention in the campaign file. Orientation value: the costate equals the lower-bound multipliers minus the upper-bound multipliers. At a sample where the ego is alongside an obstacle, the optimal cost can have a kink and the check does not apply. Solution sensitivity K0 = ∂u\_ref/∂x\_launch (3 × 6, provisional procedure).

- Central differences of the reference first input, step h\_j = 10⁻³·X\_scale,j, each perturbed problem solved with refine() started from the base reference.

- A column is valid only when both perturbed solutions have the same active set as the base.

- Repeat with step 2h. Accept the column when the two estimates agree within 10⁻³ of its largest entry.

- Otherwise store the two one-sided quotients and mark the column unavailable.

- K0 varies with the state even when the active set does not change. Do not treat it as constant.

### A9.9 Loss of an applied input (used in block S7)

Evaluation problem E(k+1). It answers: what does it cost to apply a given input at sample k+1? It is the member-1 OCP with

- stage-0 state = the measured state x(k+1),

---

<a id="pdf-page-19"></a>

## PDF page 19

[View source page](../Bimlendra_assignment_v5.pdf#page=19)

- frozen speed v\_x(k+1),

- stage i at time t\_{k+1} + i·T\_s,

- obstacle predictions made from the obstacle states measured at t\_{k+1}. Stage i then uses τ = i·T\_s in the prediction rule of A4 . This differs by one sample from a job launched at k.

Reference branch. Solve E(k+1) from the canonical cold start with the procedure of A9.2. Its solution gives u\_ref (the stage-0 input), J\_ref, the multipliers and the active set. Value of an input. Q(u) is the optimal cost of E(k+1) when the stage-0 input is fixed to u.

- How to fix the input. Do not use equal bounds lbu\_0 = ubu\_0. An interior-point QP solver has no interior for them and loses the accuracy this study needs.

- Instead, generate the reference solver with two extra stage parameters: a switch σ\_u and a vector u\_fix of three scaled inputs. Inside the model, use the effective input ũ\_eff = σ\_u·ũ + (1 − σ\_u)·u\_fix in the dynamics and in the output y.

- For every normal solve, set σ\_u = 1 at all stages. The solver then behaves as before. Confirm this once on 20 records.

- For Q(u), set σ\_u = 0 and u\_fix = D\_U⁻¹·u at stage 0, and σ\_u = 1 at all other stages. The stage-0 decision input then has no effect on cost or dynamics. Start it at the centre of its box. The QP solver may move it inside the box. That is harmless. Read the applied input from u\_fix, never from this variable. If the QP solver fails at stage 0 in this mode, raise reg\_epsilon of this solver to 10⁻⁶ and note it.

- A fixed input is a parameter. It is not subject to the input box.

- Solve with the reference configuration, started from the reference solution, to 10⁻¹⁰. Accept 10⁻⁸ with a flag.

- Check Q(u\_ref) = J\_ref within 10⁻⁹ relative.

- If the solution has a different active set from the reference, set continuation\_changed. Keep the value with the flag. Do not use it in a derivative stencil. Leave the stage- 0 input-bound rows out of this comparison, because the stage-0 decision input is a dummy here.

Loss. D(u) = Q(u) − Q(u\_ref). D is a cost difference on one branch. Near the reference it is non-negative for inputs inside the box. Elsewhere it can have either sign. Keep the sign. Curvature. With ũ = D\_U⁻¹·u, the scaled ambient Hessian is H̃ = ∂²Q/∂ũ², a full 3 × 3 matrix.

- Diagonal entries: \[Q(+h·e\_i) − 2·Q(0) + Q(−h·e\_i)\] / h².

- Mixed entries: \[Q(+h·e\_i + h·e\_j) − Q(+h·e\_i − h·e\_j) − Q(−h·e\_i + h·e\_j) + Q(−h·e\_i − h·e\_j)\] / (4·h²).

- Here Q(δ) means Q(u\_ref + D\_U·δ). Step h = 10⁻³. This needs 19 values of Q.

- The stencil may step outside the input box, because a fixed input is not subject to it.

- Repeat with h = 2·10⁻³. Accept H̃ when every entry agrees within 10⁻³ of the largest diagonal entry.

- A numerical error η in Q gives an error of about 4·η/h² in H̃ . This is why the continuation needs a tight tolerance.

- At an input bound, cross-check the diagonal entry with the one-sided stencil \[2·Q(0) − 5·Q(h) + 4·Q(2h) − Q(3h)\] / h² taken into the box.

- κ\_input = largest eigenvalue of H̃ .

First-order term. Let μ\_i^lb and μ\_i^ub be the multipliers of the stage-0 input bounds in the reference solution (A2). The solver works with scaled inputs ( A5), so these multipliers are already per unit of ũ. The scaled gradient of Q at u\_ref is

---

<a id="pdf-page-20"></a>

## PDF page 20

[View source page](../Bimlendra_assignment_v5.pdf#page=20)

g̃\_i = μ\_i^lb − μ\_i^ub. It is zero where no input bound is active. Check it against the central difference \[Q(+h·e\_i) − Q(−h·e\_i)\] / (2h) from the same stencil. γ\_g = ‖g̃ ‖. Predicted loss of the input u\_ref + β·D\_U·d, for a unit direction d: D\_pred(β, d) = β·g̃ᵀd + ½·β²·dᵀH̃ d. Before using any of this on vehicle records, verify the whole procedure on a small unconstrained linear-quadratic problem of your choice, where H̃ = D\_U·(R + BᵀPB)·D\_U is known in closed form. Orientation values: H̃ has diagonal entries of about (84–90, 90 –91, 4.6– 4.9). The input weights alone give D\_U·R·D\_U = (81, 81, 3.6). At an active input bound the first-order term dominates. With the continuation solved to 10⁻⁶ instead of 10⁻¹⁰, H̃ was wrong by up to 5 %.

### A9.10 Prediction error

- δx\_k = x(k) − x\_{k|k\_b}: the measured state minus the state that the plan with base k\_b predicted for sample k. Store the base and the age.

- For an input applied at k+1 from a plan with base k\_b: e\_pred = ‖D\_U⁻¹·K0·(x\_{k+1|k\_b} − x(k+1))‖, with K0 of E(k+1). It is available only where K0 is valid.

- In this software campaign the plant and the prediction model are almost identical. Expect δx to be very small.

### A9.11 Closed-loop outcomes

For every run record together:

- completion, collision, stop, run-off and software failure, with event times;

- the fraction of post-failure samples;

- J\_cl = Σ\_k ½‖y(k) − y\_ref(k)‖²\_W + the penalties of the soft constraints violated on the plant trajectory, summed over the observed samples. For a soft row violated by v &gt; 0 at a sample, in the units of the row, the penalty is z·v + ½·Z·v² with the weights of A4;

- a run has a software failure when any of its samples has an unusable result (A6);

- the observed duration.

Comparison rule. A shorter failed run accumulates less cost. Never rank it as better.

- Report the outcome rates over all runs.

- Compare J\_cl only on runs that both controllers completed, as paired differences. State how many pairs were used.

- Do not add an arbitrary failure penalty.

- Distinguish a controlled stop from a collision and from a run-off.

### A9.12 Timing normalization

- c\_ref = the median of time\_tot/ℓ over 500 solver calls, with ℓ = nlp\_iter. Draw 500 logged samples of F1 development runs with a stored seed. Replay each at cap 10, on the same machine and in the same session. Use only calls with a usable result and ℓ ≥ 1. Report exclusions. If fewer than 500 exist, report the number. Do not duplicate records.

- τ̃ = time\_tot / (c\_ref·ℓ), defined only for ℓ ≥ 1.

---

<a id="pdf-page-21"></a>

## PDF page 21

[View source page](../Bimlendra_assignment_v5.pdf#page=21)

- This is a diagnostic normalization. It is not the marginal price of one iteration, because every solve has a fixed overhead.

- Milliseconds always carry a fingerprint. Never transfer them from one machine to another.

### A10. Campaign file and freezes

Files. campaign\_v1.json, written and read with MATLAB jsonencode / jsondecode, plus a readable campaign\_sheet\_v1.md. Content.

- Hashes of the model, scenario and solver-setup files.

- T\_s, N, cost scaling, geometry and force definitions.

- Every solver variant with its fallback route.

- The declared initial input rule and the initial-guess rule.

- Residual scales, tolerances, derivative steps.

- Warm-up and reset boundaries.

- The splits, and the IDs of every cohort and subsample you use.

- The count grid, the analysis defaults of A16 and their thresholds.

- Which provisional conventions each result depends on.

Freezes.

1. Instrument freeze, November 27. Version 1 of the campaign file, after the checks of block S3 .

2. Analysis freeze, before the evaluation cohort is generated. Write freeze\_manifest.json with the hashes of the campaign file and of every analysis script. Email it to the PI. Then generate and analyse the evaluation cohort once.

Rules.

- A change after a freeze creates a new dated version with the reason stated.

- Results from different versions are not pooled.

- A changed configuration needs evaluation data that have not been used.

- A technical freeze does not confirm a provisional convention.

- The campaign file names the training IDs behind every fitted quantity. Just before the analysis freeze, refit every frozen quantity once on all development data that exist by then.

- Appending a new entry (a later subsample, a rule designed on development data, a hardware boundary measured later) gives a minor version: 1.1, 1.2 and so on. It is not a change of configuration. Results stay poolable when every entry they depend on is unchanged. Version 2 is the analysis freeze.

- If the PI's confirmation of the A16 defaults has not arrived when the freeze is due, freeze the defaults as written. Mark the evaluation tables "defaults unconfirmed".

### A11. Members 2, 3 and 4

All members receive the same launch state x\_{k+1|k}, computed with the model of A3. Each member warm-starts from its own previous result. Members never switch during a run. Record the horizon N\_m and the physical preview of every member.

---

<a id="pdf-page-22"></a>

## PDF page 22

[View source page](../Bimlendra_assignment_v5.pdf#page=22)

Each member has its own reference solver: the reference configuration of A5 applied to that member's OCP. Generate it together with the member. Block S8 uses it.

fresh(c) is a different object from a member. It is the first input of iterate c of one member-1 solve that started from member 1's own converged history. Member 2a starts from its own cap-1 history. Common interface. \[u, stats, state\] = member\_solve(member, x\_launch, vx, params, state, cap).

Member 2 — fixed-effort points

- 2a is member 1's binary with the cap set to 1 at run time. It needs no new code.

- 2b is a separate solver generated with nlp\_solver\_type = 'SQP\_RTI' and rti\_log\_residuals = 1, from the same OCP. Run rti\_phase = 0. Test phases 1 then 2 once. SQP\_RTI returns status 0 after every successful step, converged or not. Map its status 0 to the reason rti\_step, not to converged.

- 2b performs one update per call. It has no cap sweep, no stored iterates and no timeout. Measure one returned input and one runtime per record. Never build an RTI curve by interpolation.

Member 3 — flatness MPC Variables. With σ = ṽ + v\_r and θ = ψ̃ + ψ\_pv:

- flat state x\_f = (ẽ, ė, ψ̃ , ψ̃′, ṽ, s), where ė = dẽ/dt and ψ̃′ = dψ̃ /dt;

- flat input ν = (ν\_e, ν\_ψ, ν\_v) = (d²ẽ/dt², d²ψ̃ /dt², dṽ/dt).

Dynamics. They are linear. Discretize them exactly over T\_s:

- ẽ⁺ = ẽ + T\_s·ė + ½·T\_s²·ν\_e and ė⁺ = ė + T\_s·ν\_e

- ψ̃⁺ = ψ̃ + T\_s·ψ̃′ + ½·T\_s²·ν\_ψ and ψ̃′⁺ = ψ̃′ + T\_s·ν\_ψ

- ṽ⁺ = ṽ + T\_s·ν\_v

- s⁺ = s + T\_s·σ + ½·T\_s²·ν\_v

Physical quantities from flat variables.

- (A11.1) v\_y = ė·cos θ − σ·sin θ and γ = ψ̃′ + (κ\_p + dψ\_pv/ds)·σ

- (A11.2) A\_ν = ν\_e + κ\_p·σ² and B\_ν = ν\_v + (dv\_r/ds)·σ − κ\_p·σ·ė. Then F\_x = m·(A\_ν·sin θ + B\_ν·cos θ) and F\_y = m·(A\_ν·cos θ − B\_ν·sin θ)

- (A11.3) M\_z = I\_z·\[ν\_ψ + (dκ\_p/ds + d²ψ\_pv/ds²)·σ² + (κ\_p + dψ\_pv/ds)·(ν\_v + (dv\_r/ds)·σ)\]

In F1–F4 these reduce to γ = ψ̃′ + κ\_c·σ, B\_ ν = ν\_v − κ\_c·σ·ė and M\_z = I\_z·( ν\_ψ + κ\_c·ν\_v). Inverse maps (A11.4).

- ė = (v\_y + σ· sin θ) / cos θ and ψ̃′ = γ − (κ\_p + dψ\_pv/ds)·σ

- A\_ν = (F\_x·sin θ + F\_y·cos θ)/m and B\_ν = (F\_x·cos θ − F\_y·sin θ)/m

- ν\_e = A\_ν − κ\_p·σ²

- ν\_v = B\_ν − (dv\_r/ds)·σ + κ\_p·σ·ė

- ν\_ψ = M\_z/I\_z − (dκ\_p/ds + d²ψ\_pv/ds²)·σ² − (κ\_p + dψ\_pv/ds)·(ν\_v + (dv\_r/ds)·σ)

Formulation.

- Initial condition at the launch state: ẽ , ψ̃ , ṽ, s directly. ė and ψ̃′ from (A11.4) with the launch state's v\_y and γ.

---

<a id="pdf-page-23"></a>

## PDF page 23

[View source page](../Bimlendra_assignment_v5.pdf#page=23)

- Cost: the same y, W and W\_e as member 1, with v\_y, γ, F\_x, F\_y, M\_z computed through (A11.1)– (A11.3). Use a NONLINEAR\_LS cost.

- Envelope rows through (A11.1), with the frozen v\_x in the bounds. Soft.

- Road bounds on ẽ. Soft.

- Obstacle rows with the station state. Soft.

- Physical input bounds through (A11.2)–(A11.3). They are nonlinear here, so they are soft rows. Write each row in scaled form, F/U\_scale within the scaled box, with z = Z = 10³ per scaled unit. In F3 they include the force box of A4.

- These input rows also act at stage 0. acados defines the constraints of stage 0 separately from the path fields and from the terminal fields. Fill the stage- 0 fields too. Check their names in your acados version.

- Scales of the flat state, for every scaled comparison: (1, 1, 0.1, 0.5, 5, 10) for (ẽ, ė, ψ̃ , ψ̃′, ṽ, s).

- The applied input is (F\_x, F\_y, M\_z) of stage 0, through the maps.

- Solver: SQP with Gauss–Newton, N = 60. Default cap 1, which is the published successive linearization. Larger caps are logged.

- Cold start: map the member-1 cold start of A9.4 through (A11.4).

- Shift rule: as in A6 . At stage 0, the multipliers and slacks of the input rows take the values of the same rows of the old stage 1.

- For the multipliers of any stage i of any member, the layout rule of A2 holds with m\_i = numel(l\_i)/2 − ns\_i, where ns\_i is the number of slack variables of that stage.

Two facts to state in every comparison.

1. Members 1 and 3 do not have identical prediction models. Member 1 freezes v\_x over the horizon. The flat model implies v\_x = ė·sin θ + σ·cos θ. The two agree when the speed stays constant. They differ under braking.

2. Member 3's input bounds are soft. A returned input can lie outside the hard box and then fails the usability check of A6. Log how often.

So the converged inputs of members 1 and 3 need not coincide. Measure the difference. Do not tune it toward zero. Round-trip check. On 1000 random points (x, u) inside the bounds: apply (A11.4), then (A11.1)–(A11.3). The recovered v\_y, γ and u must equal the originals within 10⁻⁸ (scaled). This tests the algebra of the maps. It does not test that the two members are equivalent.

Member 4 — ultra-local MPC (boundary comparison) Channel models. Three decoupled models with gains α\_v = α\_e = 1/m and α\_ψ = 1/I\_z:

- longitudinal: dṽ/dt = F\_v + α\_v·F\_x

- lateral: d²ẽ/dt² = F\_e + α\_e·F\_y

- yaw: d²ψ̃ /dt² = F\_ψ + α\_ψ·M\_z

The offsets F\_v, F\_e, F\_ψ collect everything that is not modelled. They are re-estimated at every sample and held constant over the horizon. Derivative estimator: Check Algebraic Derivative Estimation

---

<a id="pdf-page-24"></a>

## PDF page 24

[View source page](../Bimlendra_assignment_v5.pdf#page=24)

Offset estimates. Let u(n) be the input applied over \[t\_n, t\_{n+1}). Average the applied inputs with the weights that match each estimator:

- first-order channel: ū(k) = Σ\_{i=0}^{4} c\_i·u(k−1−i), with c = (2.5, 4, 4.5, 4, 2.5) / 17.5;

- second-order channels: ū₂(k) = Σ\_{n=0}^{9} e\_n·u(k−1−n), with e = (3.125, 13.125, 29.25, 47.25, 60.375, 60.375, 47.25, 29.25, 13.125, 3.125) / 306.25.

Then

- F̂\_v(k) = d̂ \[ṽ\](k) − α\_v·ū\_x(k),

- F̂\_e(k) = d̂₂\[ẽ\](k) − α\_e·ū₂,y(k),

- F̂\_ψ(k) = d̂₂\[ψ̃ \](k) − α\_ψ·ū₂,z(k).

With these weights the estimate is exact whenever the true offset is constant over the window, for any sequence of piecewise-constant inputs. Unit tests, each within 10⁻¹⁰.

- d̂ of a constant is 0. d̂ of a ramp is its slope. d̂₂ of a·t² is 2a.

- Simulate dy/dt = F + α·u exactly with a random piecewise-constant input and a constant F. Check F̂ = F.

- Simulate d²y/dt² = F + α·u the same way. Check F̂ = F.

Start-up. Until 6 samples (first-order channel) or 11 samples (second-order channels) exist, set estimator\_ready = false and use a zero offset. Do not invent a history. Report start-up samples separately. Channel OCP, shown for the lateral channel. The others are analogous.

- State ξ = (ẽ, ė, F\_y,prev). Decision: the increment ΔF\_y, with F\_y = F\_y,prev + ΔF\_y. At the launch, F\_y,prev is the F\_y component of u(k), the input applied while the job runs. Scale the increment by U\_scale inside the solver (A5).

- ade.m is the function that implements d̂ and d̂₂.

- Launch values: ẽ from the launch state. ė from (A3.1) with the launch state and the frozen v\_x. For the yaw channel, ψ̃′ from (A3.2).

- Exact discretization: ẽ⁺ = ẽ + T\_s·ė + ½·T\_s²·(F̂\_e + α\_e·F\_y) and ė⁺ = ė + T\_s·(F̂\_e + α\_e·F\_y). F̂\_e is a stage parameter.

- Longitudinal channel: ṽ ⁺ = ṽ + T\_s·(F̂\_v + α\_v·F\_x).

- Horizon N\_u = 10 (0.5 s). Control horizon 5: increments are zero afterwards. Implement this with a stage parameter that multiplies ΔF: 1 at stages 0…4 and 0 afterwards. Do not use equal bounds.

- Cold start: all increments zero.

Costs.

- Lateral: stage cost ½·W\_ee·ẽ² + ½·R\_Δ·ΔF\_y², with W\_ee = 20 and R\_Δ = 10⁻⁶. Terminal cost ½·10·W\_ee·ẽ ².

- Longitudinal: the same with W\_vv = 2 on ṽ .

- Yaw: the same with W\_ψψ = 50 on ψ̃ .

Constraints.

- Hard input box on F\_prev + ΔF. In F3 it includes the force box of A4 .

---

<a id="pdf-page-25"></a>

## PDF page 25

[View source page](../Bimlendra_assignment_v5.pdf#page=25)

- Increment bounds: 3000 N per sample on the force channels, 2000 N·m per sample on the yaw channel.

- Soft road bounds on ẽ .

- Lead vehicle only, as a lower bound for passing on the left: ẽ \_i ≥ e\_o,1 + a·√max(0, 1 − ((s\_i − s\_o,1(t\_i))/b)²), with a = 2.83 m and b = 8.49 m. The stations s\_i are predicted at constant speed from the launch state. Soft, with z = Z = 10⁴ per metre.

Solver. SQP, cap 200. One iteration is exact for this linear-quadratic problem. Log the count anyway. What member 4 cannot represent. The v\_y and γ bounds. The target vehicle. Braking for an obstacle. Failures in F4 are therefore expected. Member 4 is a boundary comparison. Its discrepancy is measured. It is never a candidate controller.

### A12. Fingerprint

Machine and software.

- CPU model and clock, cores, RAM.

- Operating system and power plan ("High performance" for timing).

- MATLAB release, thread setting (-singleCompThread) and process affinity (one core).

- acados tag and commit, CasADi version.

- Compiler and flags. BLASFEO target. HPIPM version.

- Date and machine name.

On dSPACE targets (SCALEXIO and MABXIII), also.

- Core assignment of controller, load and plant.

- The core that hosts background threads and the host service.

- The measured turnaround-time cost of host-service capture.

- Start-up period scaling = 0.

- Warm-up episode and reset boundaries.

- OpenMP off. No custom threads.

### A13. Timing rules on the PC

- High-performance power plan. MATLAB started with -singleCompThread and pinned to one physical core. Not core 0, not a hyperthread sibling, not an efficiency core.

- Warm-up. Before each timed session, run a separate untimed episode of 200 solves on one fixed instance. Then reset the solver. Never delete solves from scenario runs.

- Report medians with the 5th and 95th percentiles. Keep every raw value. Flag outliers. Never delete them.

### A14. dSPACE harness for the contention test (Gate A) and the sustained-load test

(Gate B′)

Application. Two models on two different cores of the real-time processor. The core that hosts background threads and the host service runs neither.

---

<a id="pdf-page-26"></a>

## PDF page 26

[View source page](../Bimlendra_assignment_v5.pdf#page=26)

Controller model.

- A replay driver steps through a fixed library of frozen records (block S4 defines it). For each record it loads the full replay record: launch state, stage parameters and initial guess.

- An instrumented solver task runs the acados S-function with the cap port below.

- The turnaround time of every solve is recorded at the task rate in ControlDesk.

- The executed iteration count is read back and checked. It is not assumed from the commanded cap.

Load model.

- A C function writes one word per 64- byte cache line through a buffer at least twice the size of the last-level cache. Use 64 MB on SCALEXIO HCP P04 (18 MB L3) and 16 MB on MicroAutoBox III (4 MB shared L2, confirm from the data sheet).

- The buffer is allocated once at initialization.

- It runs in a 1-ms task. Each step writes a fixed number of cache lines.

- Levels w ∈ {0, 1, 2, 5, 10, 25, 50, 75, 100} %. Calibrate the number of cache lines per step, with the controller task idle, so that the load task's measured turnaround time is w × 1 ms. Log the load task's turnaround time during the runs too. For w = 100 % aim at 0.9 ms, so that the load task itself does not overrun. Record the measured value at every level.

- w = 0 means the load model runs and writes nothing. A run with no load model at all is a separate arm.

- Reference C code and porting notes: attachments/wsload/.

Cap port of the S-function. The generated S-function has no input for the iteration cap. Patch the generated code:

1. In acados\_solver\_sfunction\_&lt;name&gt;.c, increase the number passed to ssSetNumInputPorts by one.

2. Give the new port ssSetInputPortVectorDimension(S, idx, 1) and direct feed-through.

3. In mdlOutputs, immediately before &lt;name&gt;\_acados\_solve(capsule): read the port value, round it, clamp it to \[1, 200\], store it in an int cap, and call ocp\_nlp\_solver\_opts\_set(nlp\_config, nlp\_opts, "max\_iter", &amp;cap). In v0.6.0 the generated function already declares nlp\_config. The options are capsule-&gt;nlp\_opts. If your generated code differs, get both with &lt;name&gt;\_acados\_get\_nlp\_config(capsule) and &lt;name&gt;\_acados\_get\_nlp\_opts(capsule).

4. Rebuild.

5. Test on the PC first. Commanded caps 1, 3 and 10 must give nlp\_iter equal to the cap on a record that needs more iterations.

6. Regenerating the solver overwrites the patch. Keep it as a script and reapply it.

S-function ports. In ocp.simulink\_opts, switch on the inputs reset\_solver, x\_init, u\_init, pi\_init and slacks\_init, and the outputs utraj, xtraj, pi\_all and slack\_values. They are off by default. The ports for the launch state, the stage parameters, the stage references and the bounds are on by default. Feed every one of them from the replay record. A port that is left unconnected keeps a stale value, and no check on the target would reveal it. slacks\_init is ordered \[sl\_0, su\_0, …, sl\_N, su\_N\]. Timing variant of the solver. Gate A, the sustained-load test and the effort-to-power curve use a variant of the online solver with all four tolerances set to 10⁻²⁰ and nlp\_solver\_tol\_min\_step\_norm = 0. It never stops early. Every solve then executes exactly the commanded cap, and the choice of records does not depend on how many iterations a record needs.

---

<a id="pdf-page-27"></a>

## PDF page 27

[View source page](../Bimlendra_assignment_v5.pdf#page=27)

Hardware replay convention. The S-function has input ports for the initial states, inputs, equality multipliers and slacks. It has none for the inequality multipliers.

- On a target, every replayed solve therefore starts as follows. Reset the solver through the port reset\_solver. Then set states, inputs, equality multipliers and slacks from the replay record through the ports x\_init, u\_init, pi\_init and slacks\_init. The inequality multipliers start at zero.

- With the online configuration the iterates from iteration 1 on do not depend on the initial inequality multipliers. Only the residuals of iteration 0 do. A warm start that the PC accepts with 0 iterations therefore takes 1 iteration on a target.

- Whenever PC and target results are compared, replay on the PC with the same convention. Check the statement above once on the PC, on 20 records.

Build constraints. OpenMP off at code generation. No threads in custom code. Workspace allocated at initialization. Start-up period scaling 0. Warm-up (provisional). Before each timed session, run a separate 60-s episode of sustained solves. Then reset the solver state without restarting the target. Record both boundaries. Do not assume that the reset restores the cache state. Order of runs. Randomize the order of record × load level with a stored seed, or counterbalance it. Reset the full replay record before every solve. Log task priorities, core placement, preemptions and overruns.

### A15. ASM interface

The controller command (F\_x, F\_y, M\_z) acts at the centre of gravity. M\_z is the total yaw moment, positive counter-clockwise. Nominal allocation, with per-tire cornering stiffnesses C\_y,f and C\_y,r:

1. F\_yr = −2·C\_y,r·(v\_y − l\_r·γ)/v\_x.

2. F\_yf = F\_y − F\_yr.

3. δ\_f = F\_yf/(2·C\_y,f) + (v\_y + l\_f·γ)/v\_x, saturated at ±30°.

4. M\_z,drive = M\_z − l\_f·F\_yf + l\_r·F\_yr.

5. Split the total wheel torque F\_x·R\_w equally between the two sides. Add the side-total offsets ±R\_w·M\_z,drive/b\_track (right +, left −). Then T\_R − T\_L = 2·R\_w·M\_z,drive/b\_track, with b\_track the full track width. Distribute each side total over that side's driven wheels according to the ASM layout.

Interface sheet. Fill it before any ASM run:

- ASM axis and sign conventions, torque units;

- driven wheels and braking paths;

- a low-speed threshold v\_x,min = 2 m/s. Below it, hold the last steering angle and set the differential torque to zero;

- the source, time stamps and update order of (v\_x, v\_y, γ);

- saturation order and limits;

- per-tire C\_y,f, C\_y,r and the other parameters from ModelDesk.

Nominal check. On 10 000 seeded wrenches inside the input box, with v\_x drawn from \[5, 30\] m/s, v\_y from \[−1, 1\] m/s and γ from \[−0.5, 0.5\] rad/s, reconstruct M\_z = (b\_track/2)·(F\_R − F\_L) + l\_f·F\_yf − l\_r·F\_yr and the force sums from the pre-saturation commands. They must equal the request within 10⁻⁸ (scaled). Saturated commands need not reconstruct the request. In every ASM run log the requested wrench, the commands before and after saturation, and the realized wrench.

---

<a id="pdf-page-28"></a>

## PDF page 28

[View source page](../Bimlendra_assignment_v5.pdf#page=28)

Friction use in ASM. ρ\_f,ASM = the largest value over the four tires of ‖(F\_x,i, F\_y,i)‖ / (μ·F\_z,i), from the ASM tire forces. This allocation is an interface. It is not a research topic.

### A16. Analysis of state dependence (H-T and H-F)

Two questions are analysed and reported separately. The PI assigns the verdicts.

- H-T: does the iteration count needed to reach the fixed quality target depend on the state?

- H-F: do the quality curve over iteration counts, and the resulting choice of effort, depend on the state?

The settings below are development defaults. The PI confirms or changes them on December 18. Nothing changes after the analysis freeze. Descriptor sets. All columns refer to the launch sample k of the record. State quantities are those of the launch state x\_{k+1|k}, which is known at t\_k. Obstacle stations and distances are the predicted values at t\_{k+1} (A4 with τ = T\_s).

- DS0, scene only: μ, κ\_c, |κ\_c|, upper road bound, v\_r, t\_k, lead station, lead speed, lead deceleration in effect, target station, target speed.

- DS1 = DS0 + plant state: the six launch-state components, v\_x, and the obstacle distances d\_j = √(((ẽ − e\_o,j)/a)² + ((s − s\_o,j)/b)²) for j = 1, 2.

- DS2 = DS1 + history of the last usable solve: its iteration count, a cap-hit flag, log₁₀ of its final r\_diag, its numbers of rows not inactive (obstacle, envelope, road, input), the number of rows whose activity state changed against the solve before (0 when there is no solve before), and ‖δx\_k‖ (scaled).

Rules for columns:

- DS0 contains only quantities that do not depend on the ego vehicle.

- The family never enters as an indicator. It enters only through μ, κ\_c and the road bound.

- Drop a column that is constant in the training data. Record it.

- Standardize with the training mean and standard deviation (N − 1 normalization).

H-T procedure. Warm and cold labels are analysed separately.

1. Target: the primary count ℓ\_needed. Use records with status exact. Report the fractions of lower\_bound and unresolved beside every number.

2. Models: a constant (the training median), and ridge regression on DS0, on DS1 and on DS2.

3. Ridge regression. Minimize (1/n)·‖y − ȳ − Z·b‖² + λ·‖b‖² over b. Z holds the standardized columns, n is the number of training rows and the intercept ȳ is the mean target of those rows. Inside a cross-validation fold, n and ȳ are those of the rows used in that fit. The solution is b = (ZᵀZ + λ· n·I)⁻¹·Zᵀ(y − ȳ). Choose λ from {10⁻⁴, 10⁻³, …, 10³} by 5-fold cross-validation on training trajectories. Fold = mod(instance − 1, 5). Standardize once, on all training rows. Criterion: the mean squared error over all held-out rows. Ties go to the larger λ.

4. Metric: mean absolute error, without rounding the predictions.

5. Comparisons: DS0 against the constant, DS1 against DS0, DS2 against DS1. Each as a paired difference with the bootstrap of A9.1 .

---

<a id="pdf-page-29"></a>

## PDF page 29

[View source page](../Bimlendra_assignment_v5.pdf#page=29)

6. Practical-effect default: an improvement counts when it is at least the larger of 0.25 iteration and 10 % of the comparator's error, and its bootstrap interval excludes zero.

- Limit. These models are linear in the descriptors. When most labels are zero, the threshold is close to the whole error of the comparator. A result below the threshold is therefore not evidence against state dependence. Say so in the report.

- Add one table restricted to hard records (ℓ⁺\_needed ≥ 2), with the same models and the same folds.

7. Fit sets. Run the whole procedure five times: on each family alone, and on F1–F4 pooled. Each fit set has its own standardization, its own dropped columns and its own penalties. Give the number of records and trajectories of each fit set.

8. Repeat everything for ℓ⁺\_needed as a secondary table.

During development, fit on training IDs and report on calibration IDs. After the freeze, report once on the evaluation cohort. H-F procedure.

1. Count grid {0, 1, 2, 4, 8, 16, 32, 60}. Count 0 is shown in curves. It is never an action.

2. Executed-count rule: for a count c beyond the last executed iterate L, the quality is that of the returned iterate: ε(c) = ε(L). The charged count is min(c, L).

3. Targets: y\_c = log₁₀(max(ε(c), 10⁻⁶)) for each c in {1, 2, 4, 8, 16, 32, 60}.

4. Models per count: a constant (the training mean), ridge on DS0, ridge on DS1. Same penalty selection as H-T.

5. Effort prices π ∈ {10⁻⁵, 10⁻⁴, 10⁻³, 10⁻²} per iteration.

6. For each record and price: the measured cost of a count c is m(c) = ε(c) + π·min(c, L). The measured choice minimizes m(c) over the seven positive counts. The predicted choice minimizes 10^ŷ\_c + π·c. It does not know L. Ties go to the smaller count.

7. Report per price and model: the fraction of records whose predicted choice differs from the measured choice, and the mean regret m(predicted choice) − m(measured choice), each with the bootstrap interval. Analyse warm and cold labels separately. Compare DS1 against DS0, and DS0 against the constant.

8. Flag a price as degenerate when one count is the measured choice for more than 90 % of records.

9. This objective is a distance in input space plus a price. Call it that. It is not a physical loss.

Records with ref\_status = unresolved are excluded and counted. Records with eps\_kind = external are kept and flagged. The fit sets of the H-T procedure apply to the H-F procedure as well.

### A17. What is not part of this period

- No allocator, and no rule that chooses the cap online.

- No online regulator of the effort.

- No switching between controllers during a run. Each member runs alone.

- No real-time execution protocol with plan buffers, time budgets or skipped launches. The timeline of A6 is the only one.

- No thermal experiment other than the sustained-load test.

- Member 4 is a boundary comparison only.

---

<a id="pdf-page-30"></a>

## PDF page 30

[View source page](../Bimlendra_assignment_v5.pdf#page=30)

- Do not decide which of 2a and 2b is "member 2". Measure both.

- No new method for wrench allocation.

### A18. Orientation values

These come from dry runs of this plan with a different solver. They are not acados results and not targets. Use them only to notice gross errors.

| Quantity | Orientation value |
| --- | --- |
| Collisions in 84 dry-run closed loops | 0 |
| Runs with a lane change, per family (of 6) | F1–F3: 2–4. F4: 0 |
| Runs that end in a stop | 1 of 24. In a second dry run 1 of 60 |
| Solves that reach cap 200 | 2–3 % |
| Warm ℓ\_needed: share of zeros, median, 90th percentile, maximum | 48 %, 1, 1, 29 |
| Cold ℓ\_needed: share of zeros, median, 90th percentile, maximum | 3 %, 4, 9, 53 |
| Cold references resolved | 87–97 % per family |
| Records with a basin flag | 22–40 % |
| H-T mean absolute error, warm: constant / DS0 / DS1 / DS2 | 0.74 / 0.66 / 0.61 / 0.52 |
| H-T mean absolute error, cold: constant / DS0 / DS1 / DS2 | 3.41 / 2.81 / 2.63 / 2.27 |
| H-F: price 10⁻² for warm starts | degenerate: count 1 chosen for 96 % |
| Coupling: records with a nonzero Δ, optimizer-only variant | 4 of 32 |
| Coupling: largest Δ | +42 to +46, in F4 |
| Fixed-cap loops: share of zero warm labels at caps 1 and 2 | One dry run: 37 % and 32 %, against 51 % at cap 200. Another dry run: no clear difference |
| Loss study: D at β = 0.01, interior record, per direction | about 4·10⁻³ along F\_x or F\_y, and 2·10⁻⁴ along M\_z |
| Loss study: relative error of the predicted loss | below 10⁻⁴ |

---

<a id="pdf-page-31"></a>

## PDF page 31

[View source page](../Bimlendra_assignment_v5.pdf#page=31)

### Part B — Work blocks

### B0. Schedule and priorities

| Week | Dates | Block | Where |
| --- | --- | --- | --- |
| 1 | Nov 16–20 | S3a Model, closed loop, pilot | anywhere |
| 2 | Nov 23–27 | S3b Offline tools, checks, instrument certificate | anywhere |
| 3 | Nov 30–Dec 4 | S4 Dataset v1, state dependence, Gate A preparation | campus for Gate A |
| 4 | Dec 7–11 | S5 Coupling, fixed-cap loops, ASM check | campus for ASM |
| 5 | Dec 14–18 | S6 Gate A, sustained-load test, member 3, checkpoint | campus |
| 6 | Dec 21–25 | S7 Loss study | anywhere |
| 7 | Dec 28–Jan 1 | S8a Signatures, footprint, members 2b and 4, evaluation cohort | anywhere |
| 8 | Jan 4–8 | S8b MicroAutoBox III, cross-platform replay, results package | campus |
| 9 | Jan 11–15 | S9 Handover | campus |

All blocks are scheduled to be completed. If you fall behind, finish the core items first. Core items, never dropped.

- The instrument certificate (S3).

- The first-batch dataset with labels and the H-T/H-F tables (S4).

- The paired coupling interventions (S5).

- The loss study, steps 1–7 (S7).

- Gate A on SCALEXIO or MicroAutoBox III (S6).

- The signatures of members 1, 2a and 3 with their footprint (S8a).

- The evaluation-cohort analysis (S8a).

- The handover (S9).

A week that overflows. Finish its core items first. Move its unfinished steps to the next week, and drop from the list above to make room. Write it in the weekly log.

### S3a (Nov 16–20) — Model, closed loop and pilot

Question. Does the corrected problem of Part A run in closed loop and behave as a driving scenario should? Steps.

1. Kickoff audit

- status\_at\_start.md: the commit that runs, the checks that pass, missing inputs, available machines.

- source\_manifest.md: every source file with its hash.

- api\_check.m: runs every call of A2 once and prints the result. Run it first on a solver you already have, regenerated with store\_iterates and eval\_residual\_at\_max\_iter switched on. Run it

---

<a id="pdf-page-32"></a>

## PDF page 32

[View source page](../Bimlendra_assignment_v5.pdf#page=32)

again on the new solver at the end of the week. The timeout option, SQP\_RTI and the C memory calls are checked when they are first used (S3b, S8a).

2. Model and OCP

- Build the 6-state model (A3), the constraints (A4, with the F3 force box) and the cost (A5), with the scaled inputs of A5.

- One function builds the OCP. The online and reference solvers are generated from it with different options (A5). Give the two solvers different model names and output folders.

- Build the plant with the low-speed rules (A3), the scenario generator (A7) and the collision metric (A4).

- Keep the old 5-state code on a separate branch. It produces no data from now on.

3. Closed loop and logger

- Implement the timeline of A6 in a script loop: launch state, stage times, shifted initial guess, usability check, hold rule, post-failure flag.

- Implement the logger of A8.

4. Pilot Run F1–F4 training IDs 1 –6 (24 runs) at cap 200. Report per run:

- completion, collision (three flags of A4 ), stop, run-off, with times;

- lane change: the largest ẽ and the time spent with ẽ &gt; 1.875 m;

- smallest v\_x, largest slack per constraint group, friction use in F3;

- cap hits, failures, counts of each input source;

- iterations: minimum, median, 90th percentile, maximum. For one run per family plot: the path in Cartesian coordinates with the body rectangles at five times, the states, the inputs, nlp\_iter and the rows that are not inactive. If a collision occurs: stop that run at the event, keep it, and find out whether it is a geometry or logging error. A collision alone does not cancel the campaign.

5. First replay tools and throughput

- Write a first version of replay\_setup and run, for the 20 label samples of 4 pilot runs, one online run and one reference solve from the logged warm start and from the cold start.

- Record for this batch: elapsed time, your attention time, failures and retries, RAM and disk.

- From it, estimate the machine time of the first batch and of the expansion (A7). Write the estimate in throughput.md.

Deliverables README.md (how to install and how to regenerate the pilot), status\_at\_start.md, source\_manifest.md, api\_check.m with its output, the model, solver, plant, scenario and collision code, run\_instance.m, the pilot run files, pilot\_report.md, throughput.md. Self-check.

- Every call of A2 was tried and its result is written down.

- The pilot report has all 24 runs, including any that ended early.

- No field holds a fabricated zero.

---

<a id="pdf-page-33"></a>

## PDF page 33

[View source page](../Bimlendra_assignment_v5.pdf#page=33)

### S3b (Nov 23–27) — Offline tools, checks and the instrument certificate

Question. Can a logged solve be reproduced exactly, and are its labels and failure handling correct? Steps.

1. Offline tools

- replay\_setup(solver, record, start): reset, stage- 0 bounds = launch state, all stage parameters, stage references and stage bounds, full iterate. start is warm (the logged initial guess) or cold (A9.4).

- online\_run(record, start): online configuration, cap 200, stored iterates. Returns the first input of every iterate, the stat table and the status.

- refine(z) and reference\_for(record, start): the procedure of A9.2 .

- make\_labels(...): the quantities of A9.3 to A9.6.

- A writer for the label table and the descriptor table of A8.

2. Failure tests The nine cases of A6 , with the test hook. Save one trace per case.

3. Checks Each check becomes one row of the certificate. Checks 2 and 8 do not block the first batch. If the week overflows, deliver them on December 4 as an addendum to the certificate.

1. Cap and termination. On 10 records that need more iterations, caps 1, 3 and 10 give nlp\_iter equal to the cap and status 2. A converged record gives status 0.

2. Timeout. Generate a separate test variant of the online solver with timeout\_max\_time = 0.002 and heuristic ZERO. Run it on a hard record. Record the status, the elapsed time, the overrun and the result of each usability check. The result does not have to be usable.

3. Replay equality. On 20 seeded logged samples (5 per family, including cap hits if any exist), re-solve from the replay record with the logged cap. The returned iterate must equal the logged one (A9.1).

4. Prefix equality. On the same samples, runs with caps 3 and 10 must reproduce the first 3 and 10 iterates of the cap-200 run.

5. Label reproducibility. Run the label tools twice on the 20 samples. Values and statuses must be identical.

6. Failure handling. The nine traces of step 2 show the expected behaviour.

7. Cost value. Log the cost\_scaling vector in effect. Generate one test solver with N = 1, zero terminal weight and qp\_solver\_cond\_N = 1. Call reset(). Set the stage-0 state with set('x', x0, 0), a scaled input with set('u', u0, 0) and a stage reference with cost\_y\_ref. Leave the slacks at zero. Do not solve. Call get\_cost(). The value must equal ½·‖y − y\_ref‖²\_W computed by hand in physical units, within 10⁻¹² relative. This one number checks the weights, the cost scaling, the input scaling and the units of the reference.

8. Costate sign. The check of A9.8 on 10 development records.

9. Residual mapping. The check of A9.7 .

10. Reference coverage. On 100 seeded pilot samples (25 per family), report the rate of each outcome of A9.2 for warm and cold starts. Run it with both regularization variants of A5 and choose one by the rule given there. Report the outcomes separately for samples with and without an obstacle row that is not inactive. There is no target rate. If fewer than 80 % of warm references resolve with the chosen variant, try the other fallback options of A5 in order and report each.

---

<a id="pdf-page-34"></a>

## PDF page 34

[View source page](../Bimlendra_assignment_v5.pdf#page=34)

11. Plant invariant. On every pilot run, the quantity c of A3 stays within 10⁻⁹ m/s of its initial value. Exclude the samples after a low-speed rule has acted.

12. Reference speed. (a) Take 10 pilot samples whose online run converged and whose reference has no obstacle row at\_bound or violated at the stages 1…N−1. Started from the online result, refine() must reach 10⁻¹⁰ within 5 iterations. If it needs more, the scaling or the regularization of A5 is not in effect. Stop and find out why. (b) Take 10 pilot samples whose reference has an obstacle row at\_bound or violated before the terminal stage. Record the number of iterations and the mean contraction factor of the residual. There is no pass criterion for these (A5).

13. Regularization neutrality. Generate a test variant of the online solver with regularize\_method = 'NO\_REGULARIZE'. On 20 pilot samples it must give the same iteration counts and first inputs as the online solver (the equality test of A9.1 with both constants set to 10⁻⁶). If it does not, the online configuration becomes 'NO\_REGULARIZE' before the freeze (A5). Report every sample on which either variant fails.

4. Certificate and campaign file

- instrument\_certificate.md: one row per check, with the measured result or the reason it is unverified.

- campaign\_v1.json and campaign\_sheet\_v1.md (A10).

- Both are due on Friday, November 27 .

5. Start the first batch (7 h, after the freeze). Generate the first-batch instances (A7). Start their closed loops and labels as unattended runs over the weekend. Check the logs once a day.

Deliverables (Nov 27). The offline tools, the nine failure traces, instrument\_certificate.md, campaign\_v1.json, campaign\_sheet\_v1.md, fingerprint. Self-check.

- Every certificate row has a number or a reason.

- The repository regenerates the pilot from a clean checkout. The PI tests this on November 25.

### S4 (Nov 30–Dec 4) — Dataset v1, state dependence, Gate A preparation

Question. What does the quality curve over iterations look like on the primary scenario, and does it depend on the state? Steps.

1. Dataset

- First batch: training IDs 1–20 and calibration IDs 151–160 of F1 –F4, member 1, cap 200.

- Label records: samples k = 1, 9, …, 153 of every run. Fewer when a run ended early.

- For every record: the warm and cold online runs, their references and labels (A9.2 to A9.6).

- Then the expansion of A7 , as an unattended run.

- Save instance\_library\_v1.mat, the run files, the label table, the descriptor table and v1\_datacard.md.

---

<a id="pdf-page-35"></a>

## PDF page 35

[View source page](../Bimlendra_assignment_v5.pdf#page=35)

2. Processing, v1\_process.m Development data only.

- Fig. 1: 20 random warm curves ε(ℓ) per family on a log scale. Plot positive values only. Mark zero-error points separately. Draw the line ε = 0.01. The same for cold curves, labelled provisional.

- Table 1, per family and start: share of zeros, median, 90th percentile and maximum of ℓ\_needed. ℓ⁺\_needed beside it. Fractions of each label status, each no\_hit\_reason, each branch value, and of basin flags.

- Fig. 2: ℓ\_needed against v\_x, the obstacle distance d₁ (A16), the number of rows not inactive, and ‖δx‖, with running medians.

- Fig. 3: cold against warm counts.

- Fig. 4: nlp\_iter along time for 10 runs, with marks where an activity state changes.

- Table 2: closed-loop outcomes per family (A9.11).

- c\_ref and the distribution of τ̃ per family (A9.12).

3. Rate fits, rate\_fits.m

- For each warm online run, iterates 0 to min(L, 60), take the longest window of consecutive iterates at the end that does not contain iterate 0, has ε above 10⁻¹² and r\_diag above 0 at every iterate, and has the same obstacle state obs\_j at every iterate. Use natural logarithms.

- If the window has at least 4 points, fit log ε(j) against j by least squares. The slope is log q\_ε. Fit log r\_diag(j) on the same window. The slope is log q\_r.

- Store the window, R² and the reason for every excluded record.

- Also store the first-step ratio ρ₁ = ε(1)/ε(0). It is usually much smaller than the later rate.

- Report per family: availability, the 5th, 50th and 95th percentile of both rates, q\_ε against q\_r, and ρ₁ beside q\_ε. They are different quantities and need not agree.

4. H-T and H-F tables, htf\_analyze.m Implement A16. Fit on training IDs. Report on calibration IDs. The script reads the label table and the descriptor table of A8 and a JSON list of column names, so that it runs on any table with these columns.

5. State sweep at a frozen scene

- Records: 5 per family, drawn with a seed from training runs 1–20 among records whose cold reference has an obstacle row that is not inactive. If fewer exist, take all.

- Keep the scene, the frozen v\_x and the other launch-state components. Perturb the launch state on the grid ẽ + {−0.5, −0.25, 0, 0.25, 0.5} m × ṽ + {−2, −1, 0, 1, 2} m/s.

- At each of the 25 points: build the canonical cold start from the perturbed launch state, run the cold online run and its reference (A9.2), and store ℓ\_needed with its status and the passing sides.

- Deliver per record a 5 × 5 table of counts with the passing sides marked, the range of counts over all points, the range over points with the same passing sides as the centre, and the unresolved fraction.

- Self-check: the centre point reproduces the record's cold label.

- This sweep shows state dependence with the scene held fixed. It uses the cold start, so label it provisional.

- The grid shifts ṽ while v\_x stays frozen. Such states do not satisfy the plant invariant of A3. The sweep probes the optimization problem. It does not visit states the plant can reach. Say so.

---

<a id="pdf-page-36"></a>

## PDF page 36

[View source page](../Bimlendra_assignment_v5.pdf#page=36)

6. Gate A preparation

- Library. Up to 5 records per family in each of two strata: an obstacle row not inactive in the logged solve, or all obstacle rows inactive. That is up to 40 records, drawn with a seed from training runs. Replay each with the timing variant of A14 at cap 5, under the hardware replay convention. A record is eligible when that replay returns a usable result. Store the exclusions and any empty stratum.

- Convention check. On 20 records, confirm on the PC the statement of A14 : with the online configuration, a replay that starts with zero inequality multipliers gives the same iterates from iteration 1 on as the logged solve. Add the result to the certificate as an addendum.

- Cap port. Patch the S-function and test it on the PC (A14).

- Application. Build the application of A14 on SCALEXIO HCP P04, with your existing acados build for this target (A1). Calibrate the load levels. Record the calibration table.

- If the application does not run on the target by the end of this block, tell the PI at once. Gate A in S6 depends on it.

- Dry run. 10 records at w = 0 and w = 100 %, and with no load model.

Deliverables The dataset files and datacard, v1\_process.m, rate\_fits.m, htf\_analyze.m with their outputs, the state-sweep tables, HOWTO\_regenerate\_v1.md, the Gate A library, the ConfigurationDesk project, the load code, the calibration table and the dry-run log. Self-check.

- Rerunning instance (F2, 17) reproduces its run file.

- Every table shows its number of records and trajectories and its status fractions.

- A flat curve family is reported as it is. Nothing is tuned afterwards.

### S5 (Dec 7–11) — Coupling, fixed-cap loops, ASM check

Question. Does the effort spent on one solve change what the next solves need? Through the optimizer's memory, through the plant, or both? Notation. job(k) is the job launched at sample k. Run with cap c, it returns the iterate z\_c and the first input u\_c. The anchor is c = 200.

Paired interventions Records. 20 per family. Draw them with a seed among samples k ∈ {8, 16, …, 144} of training runs 1–20:

- 8 where an obstacle row is not inactive in the logged solve of sample k and that solve took at least 3 iterations;

- 8 where all obstacle rows are inactive and that solve took at least 3 iterations;

- 4 where that solve took at most 2 iterations. Caps of 2 and more do not bind for these. They are controls.

The strata use properties of the logged solve of sample k. They are fixed before any intervention. If a stratum has fewer records, take all and say so. Go to 40 per family if time allows.

---

<a id="pdf-page-37"></a>

## PDF page 37

[View source page](../Bimlendra_assignment_v5.pdf#page=37)

Protocol for one record, for each prior cap c ∈ {1, 2, 4, 8, 16, 200}:

1. Rebuild job(k) from its replay record. Run it with cap c. Store z\_c, u\_c, the status and the usability result. If the result is unusable, that pair (record, c) is ineligible. Count it. Store L\_200, the number of iterations of the anchor run. The pair (record, c) is binding when L\_200 &gt; c. With a cap that does not bind, z\_c equals z\_200 and every difference is zero by construction.

2. If the anchor run did not converge, mark the record "cap200 anchor" and report it in a separate table.

3. The plant state x(k+1) is the logged one for every c. It was reached with u(k), which does not depend on c.

4. Run job(k+1) in three variants.

| Variant | Input applied at k+1 | Launch state of job(k+1) | Warm start of job(k+1) |
| --- | --- | --- | --- |
| optimizer-only (primary) | u\_200 | from x(k+1) and u\_200 | shift(z\_c) |
| plant-only | u\_c | from x(k+1) and u\_c | shift(z\_200) |
| joint | u\_c | from x(k+1) and u\_c | shift(z\_c) |

Run job(k+1) with cap 200 and stored iterates. Compute its reference (A9.2) and its labels from iterates 0…60.

5. Store per (record, c, variant): ℓ\_needed and ℓ⁺\_needed with status, the error of the initial guess ε(0), the number of iterations to status 0 (or "cap"), and ‖D\_U⁻¹(u\_c − u\_200)‖.

- Each count is measured against the reference of its own job(k+1). Also store how that reference compares with the reference of the c = 200 run of the same variant: the scaled distance of the two first inputs, the difference of J\_ref, and the passing sides. The pair has the same reference when the first inputs differ by at most 10⁻⁶ (scaled) and the sides agree.

6. Propagation (optimizer-only and joint variants). Continue the closed loop with cap 200. Each variant applies its own results from sample k+2 on. Store the labels of job(k+2) and job(k+3).

7. Sustained intervention (joint variant, on a seeded half of the records). Use cap c at k and k+1, then cap 200: store the label of job(k+2). Use cap c at k, k+1 and k+2, then cap 200: store the label of job(k+3).

8. Apply the hold rule (A6) after any unusable result inside a variant, and flag that variant.

In F1–F4 the obstacle predictions of job(k+1) depend only on time. They are equal in the three variants. Check this once and write it in the report. The frozen v\_x and the envelope bounds of job(k+1) are also equal, because x(k+1) is the same. In the propagation jobs k+2 and k+3 they differ between variants. Processing, coupling\_process.m.

- Δ = ℓ\_needed(job(k+1) | c = 1) − ℓ\_needed(job(k+1) | c = 200), per variant. Δ⁺ with the secondary count. The same for c = 2, 4, 8, 16.

- A difference is resolved when both counts are exact. It is bounded when one count is a lower bound. It is unresolved otherwise.

- Report the share of binding pairs for each c.

- Report every statistic below three times: for all eligible pairs, for binding pairs, and for binding pairs with the same reference.

- List the pairs with a different reference in a separate table. For them Δ compares the iterations to two different solutions. It is not a measure of coupling.

---

<a id="pdf-page-38"></a>

## PDF page 38

[View source page](../Bimlendra_assignment_v5.pdf#page=38)

- Per family, per stratum and pooled, report:

- the numbers of resolved, bounded and unresolved differences;

- the number of nonzero Δ and the fraction with Δ &lt; 0;

- the median of the resolved |Δ| with its bootstrap interval (A9.1);

- a conservative interval for that median: recompute it after giving every bounded or unresolved difference its smallest possible |Δ|, then its largest. If the largest is unbounded, write "no finite upper end". A possible range that crosses zero has smallest |Δ| = 0.

- The continuous descriptors: the change of ε(0) and of the iterations to status 0 against the anchor, plotted against ‖D\_U⁻¹(u\_c − u\_200)‖, v\_x and d₁.

- The propagation table (k+1, k+2, k+3) and the sustained table.

- Every case with Δ &lt; 0, with its full curves.

You report the numbers. The PI assigns the coupling category. A median of zero is a valid result. Self-check. The joint variant with c = 200 reproduces the dataset label of sample k+1.

Fixed-cap closed loops

- Run training IDs 1–10 of each family with the cap fixed at 1, 2, 4 and 8 for the whole run (160 runs), timeline A6.

- Label the warm start at the label samples with the tools of S3b.

- Compare with the cap-200 loops on the same IDs: label distributions, the error ε of the input actually returned at each label sample, and the closed-loop outcomes under the comparison rule of A9.11.

- These loops visit different states from the cap- 200 loops. This is a different experiment from the paired interventions. Report it separately.

ASM check Question. What changes when the plant has tires, load transfer and actuators? This is an offline simulation: Simulink on the PC, or VEOS. It makes no real-time claim. The timing is ideal, as in A6.

1. Fill the interface sheet and run the nominal allocation check (A15).

2. Parameterize ASM in ModelDesk to the values of A3. Match the tire cornering stiffness to C\_y at small slip. Set the road friction coefficient to the family's μ. Export the parameter set.

3. Build the Simulink model, fixed step 1 ms. It needs these blocks:

- Path projection. From the ASM pose to (ẽ, ψ̃ , s), and from the body velocities to (v\_x, v\_y, γ). ṽ = v\_x·cos θ − v\_y·sin θ − v\_r (A3). F1 and F3 are straight roads along the x-axis.

- Prediction. The launch state x\_{k+1|k} from the projected state and the applied input (A6, step 4).

- Solver. The member-1 S-function with N = 60, at cap 200, with the ports of A14 . Reset the solver at every step. Its initial-guess ports are fed by a shift block that implements shift(z) from the last usable result. The first call uses the cold start (A9.4). This is the hardware replay convention.

- Usability and hold. The checks and the hold rule of A6 , and a one-sample delay on the applied input.

- Allocation (A15) and the ASM vehicle.

---

<a id="pdf-page-39"></a>

## PDF page 39

[View source page](../Bimlendra_assignment_v5.pdf#page=39)

- The obstacles stay in your scenario block. They are not ASM traffic.

4. Initial condition. Start ASM at speed v\_x0 on the reference path. Set ẽ ₀ and ψ̃₀ of the instance if the ASM manoeuvre settings allow it. Otherwise start aligned with the path and record that deviation.

5. Run F3 training ID 1, then F1 training ID 1.

6. Compare with runs of the same instances on the plant of A3 . For this comparison rerun these two instances in the script loop with the hardware replay convention, so that nlp\_iter is counted in the same way:

- overlays of states, inputs, allocation outputs, tire forces and slip;

- smallest clearance, the RMS of ẽ and of ψ̃ over the run, nlp\_iter statistics;

- for F3: the friction use ρ\_f,ASM (A15). This is the only place in this plan where tire grip is real.

Deliver vehicle\_cl\_asm.slx, allocation.m, path\_projection.m, the ModelDesk parameter file, the interface sheet, the run files, the overlays and asm\_report.md with a table of deviations and a list of observed mismatch effects. Deliverables (Dec 11). coupling\_protocol.m, coupling\_process.m, tables, figures, coupling\_report.md. The fixed-cap run files and their comparison tables. The ASM files listed above.

### S6 (Dec 14–18) — Gate A, sustained-load test, member 3, checkpoint

Gate A and the sustained-load test need the laboratory. It is the last week before the closure. Do them first.

Gate A on SCALEXIO Question. Does a controlled background memory load change the turnaround time of the same solver work?

- Use the frozen library of S4 and the harness of A14.

- In every session, for every record and load level: 20 solves at cap 5 with the timing variant of A14 .

- Three sessions on separate days. In each session also run the arm with no load model.

- Before each session run the warm-up episode. Use the randomized order. Check that every solve executed 5 iterations. Exclude and count the others.

Decision rule. Write it in your log before you look at the results.

- Median of a record at a load level = the median of its solves at that level, pooled over the sessions.

- Spread of a record = the largest minus the smallest of its per-session medians at w = 0, and not less than the resolution of the turnaround-time measurement.

- Condition (a): the median at w = 100 % exceeds the median at w = 0 by more than three times the spread.

- Condition (b): from one load level to the next, the median never decreases by more than the spread.

- Pass when at least 80 % of the eligible records satisfy (a) and (b).

- Otherwise not passed. Report the fractions for (a) and (b) separately.

- With two sessions the result is provisional. With one session the spread does not exist. Report the medians only, without a verdict.

A pass, a non-pass and a provisional result are all valid deliverables.

---

<a id="pdf-page-40"></a>

## PDF page 40

[View source page](../Bimlendra_assignment_v5.pdf#page=40)

Processing, gateA\_process.m. Raw curves of turnaround time against w for every record. Medians with 5th and 95th percentiles. The measured load at each level. Overruns. gateA\_SCALEXIO\_report.md with fingerprint.

Sustained-load test on SCALEXIO

- 10 fixed library records, cap 10, timing variant of A14 . The solver task solves one record per period, cycling through the 10 records. No load model.

- Task period = 1.1 × the 99th percentile of the turnaround time measured in the warm-up. The processor is then busy about 90 % of the time. Record the period.

- Log the idle temperature for one minute before the warm-up. The temperature rise is the mean of the late window minus that idle value.

- Each run: the 60-s warm-up, then 25 minutes. Three runs.

- Throughput of a 10-s window = (sum of nlp\_iter) / (sum of turnaround times) in that window. It is the number of iterations per second of solver time.

- Latency per iteration of a solve = turnaround time / nlp\_iter. Report its median, 95th and 99th percentile.

- Read the processor temperature from its thermal zone if you can. Record the path. Otherwise write "unavailable".

Reading (provisional). Early = minutes 1 to 3. Late = minutes 20 to 25. Ratio = late median throughput / early median throughput.

- Temperature rise of at least 10 °C, ratio at least 0.97 and a 99th-percentile latency that changes by less than 5 %: thermal effects are unlikely under the tested conditions.

- Ratio at least 0.97 with a temperature rise below 10 °C: the test did not heat the processor. It is inconclusive.

- Ratio at least 0.97, temperature rise of at least 10 °C, and a 99th-percentile latency that changes by 5 % or more: the throughput is stable and the latency tail is affected. Report it in these words.

- Give the reading of each run. The reading of the test is the one that at least two of the three runs share. Otherwise the test is inconclusive.

- Ratio at most 0.90: tell the PI at once. Do not attribute it to clock changes without clock evidence.

- Ratio between 0.90 and 0.97: inconclusive.

- No temperature: report only the comparison of early and late. Do not use the words hot or cold.

Deliver gateBprime\_protocol.m, the logs, one figure and gateBprime\_SCALEXIO\_report.md.

Member 3

- Implement member 3 (A11): maps, OCP, online solver and reference solver.

- Run the round-trip check of A11 .

- Run training ID 1 of F1 and of F4 under A6 .

- Write the constraint-correspondence table: for every row of A4 , whether it is hard, soft, nonlinear or absent in members 1 and 3.

- Optional, only if the PI has supplied the published test case: run it with member 3 and compare with the published errors. Write your tolerance in the log before the run. This item is the first to drop.

---

<a id="pdf-page-41"></a>

## PDF page 41

[View source page](../Bimlendra_assignment_v5.pdf#page=41)

Preparation of the loss study

- Regenerate the reference solver with the fixable first input of A9.9. Confirm on 20 records that it reproduces the references of the dataset when σ\_u = 1.

- Implement Q(u) and the stencils of A9.9 in loss\_tools.m.

- Verify them on a small unconstrained linear-quadratic problem: H̃ , g̃ and K0 against their closed forms.

Signature runs started

- Write stream\_replay.m (S8a): it steps through a logged member- 1 run and lets a given member solve at every sample from the logged launch state and scene, with its own shifted warm start.

- Generate the streams of S8a for members 1, 2a and 3 and start their unattended sweeps.

Checkpoint on December 18 Send the PI:

- the first proposal figures: curve families, state-dependence tables, state sweep, coupling, Gate A;

- the list of open issues.

Your request to confirm the analysis defaults of A16 goes out earlier, with the December 11 delivery. The PI runs your scripts on December 18. Deliverables (Dec 18). The Gate A and sustained-load reports with their logs. ocp\_member3.m, flat\_maps.m, the round-trip result and the correspondence table. loss\_tools.m with the linear-quadratic check. stream\_replay.m. The checkpoint figures and the list of open issues.

### S7 (Dec 21–25) — Loss study of prescribed inputs

Question. When do local curvature and multiplier quantities predict the loss, and the ranking, of an input that is applied instead of the reference input? All definitions are in A9.9 . The tools were prepared in S6 . Records. Each record is a sample k+1 at which candidate inputs are compared.

- Candidates: k is a label sample with 9 ≤ k ≤ 145, of training runs 1–20 or calibration runs 151– 160. The record is the sample k+1. The dataset then holds the reference of the logged job(k), and the jobs k−1, k−2 and k−3 exist.

- First compute the reference of E(k+1) for every candidate (step 1). The strata need it.

- Draw 20 per family with a seed: 10 from training runs and 10 from calibration runs. In each half, 5 where an obstacle row is not inactive in the reference of E(k+1) and 5 where all are inactive. Take what exists if a stratum is short.

- Use only single -branch records: the cold reference of E(k+1) and the reference of the logged job(k) pass every obstacle on the same side, and their first inputs differ by at most 10⁻³ (scaled). Count the candidates that this rule rejects.

- Separately, analyse 5 rejected records per family through steps 1 to 4 and report them on their own.

- For the scene contrast of step 7: the samples k+1 = 22 of 5 training runs per family. Sample 21 is not a label sample. Compute the reference of the logged job(21) for these records first.

---

<a id="pdf-page-42"></a>

## PDF page 42

[View source page](../Bimlendra_assignment_v5.pdf#page=42)

Steps.

1. Reference (per record). Build E(k+1). Compute its reference from the cold start. Check Q(u\_ref) = J\_ref and D(u\_ref) = 0.

2. Derivatives. H̃ with both steps, g̃ with its check, K0 of E(k+1) (A9.8, A9.9). Store every validity flag. Report κ\_input and γ\_g per record and their distribution per regime.

3. Prediction test. For β ∈ {0.01, 0.02, 0.04} and d ∈ {±e₁, ±e₂, ±e₃}: compute D(u\_ref + β·D\_U·d) and D\_pred. Skip points outside the hard input box and count them. Report the residuals by regime:

- input bound active: a stage-0 input bound is at its bound in the reference;

- obstacle-active: otherwise, and an obstacle row is not inactive;

- other row active: otherwise, and an envelope or road row is not inactive;

- interior: none of these. The relative residual of a point is |D − D\_pred| / max(|D|, 10⁻⁹·max(1, J\_ref)).

4. Candidate inputs at k+1. For each, δ u = candidate − u\_ref, the measured D, and the predicted loss g̃ᵀδ ũ + ½·δũᵀH̃ δũ with δũ = D\_U⁻¹·δu.

- fresh(1), fresh(2), fresh(4): the first input of iterate 1, 2, 4 of the logged job(k). If the job converged before that iterate, the candidate equals the converged input. Mark it as a tie.

- fresh(final): the first input returned by the logged job(k). Label it converged or cap200.

- stale(a) for a = 1, 2, 3: the input for sample k+1 in the plan returned by job(k−a). That is stage a of that plan.

- hold: u(k).

5. Simpler weights. Compare three simpler predictions of D on calibration records:

- constant weight: D ≈ ½·w·‖δũ‖², with w fitted by least squares on D over the candidates of step 4 of the training records;

- costate weight: D ≈ ½·c·‖λ̃₀‖·‖δũ‖², with c fitted in the same way. λ̃₀ is the costate of the E(k+1) reference, multiplied element by element by X\_scale;

- input weights only: D ≈ ½·δũᵀ(D\_U·R·D\_U)δũ, with R the input block of W. Nothing is fitted.

6. Ranking. For each record rank the candidates by predicted loss and by D. Exclude ties. Report the fraction of pairs ordered differently, the regret of the candidate that the prediction ranks first, the largest errors by regime, and the fraction of unavailable predictions.

7. Stale plans and holds.

- For stale(a): e\_pred (A9.10), and the loss predicted from δu = K0·(x\_{k+1|k\_b} − x(k+1)) alone. Report which fraction of D it explains. No plan predicted a state for the hold input, so e\_pred does not exist for hold.

- For hold, the prediction δu ≈ −T\_s·K0·f(x(k+1), u(k)), with f the right-hand side of A3 . It ignores the motion of the obstacles between the two samples. State this limit.

- Truncated launching solve: rerun job(k−a) with cap 2 from its replay record and take the stale input from that plan.

- Scene contrast, on the records with k+1 = 22: build E(k+1) once with the obstacle predictions made at t\_{k+1}, and once with the predictions made at the base of the stale plan. Elsewhere in these families the two coincide.

---

<a id="pdf-page-43"></a>

## PDF page 43

[View source page](../Bimlendra_assignment_v5.pdf#page=43)

8. Emulated prediction error. The plant and the model are nearly identical, so the real prediction error is tiny. Emulate one.

- Per record draw 3 unit directions in scaled state space with a seed. Use magnitudes ρ ∈ {0.02, 0.05}.

- x\_pred = x(k+1) + ρ·X\_scale ⊙ direction.

- u\_plan = the reference first input of the evaluation problem posed at x\_pred with the same scene.

- Measure D(u\_plan) at the true state x(k+1). Compare it with the predicted loss for δu = K0·(x\_pred − x(k+1)).

- Report by regime. Name this "emulated prediction error". Flag points where the passing side changes.

9. Multistep comparison (5 records per family).

- Variants: fresh(final) as the baseline, fresh(1), stale(1), stale(3), hold.

- Apply the variant at k+1. Then run the closed loop of A6 at cap 200. All variants start from the same optimizer memory: the stored iterate of the logged job(k).

- Windows of 20 and of 60 samples from k+1. If the run ends earlier, record the length.

- Two forms per window. Truncated: the closed-loop cost of A9.11 over the window. Closed: the truncated cost plus J\_ref of the evaluation problem at the window's end state.

- ΔJ = variant − baseline. Report the four values per candidate beside D, and the rank correlation between D and each of them.

- Orientation value: over 20 samples the truncated difference often has the opposite sign of D, because the preview is 60 samples.

- Local D and multistep ΔJ are different quantities. Keep them apart.

10. Potential-loss tables. Where the relative prediction residual exceeds 10 % on training records, tabulate D of fresh(c) by cap and of stale(a) by age, per regime. Check the table on calibration records. Name it "loss of a prescribed input". It is not an expected loss under real timing.

Deliverables (Dec 25). loss\_tools.m, losses\_protocol.m, losses\_process.m, the raw continuation records, the tables and figures, losses\_report.md. Self-check.

- D(u\_ref) = 0 within 10⁻⁹·max(1, J\_ref) on every record.

- H̃ agrees between the two steps on the records you use.

- g̃ agrees with its finite-difference check.

- A failed local prediction with a documented table is a valid result.

Hours. Steps 1–4: 16. Steps 5–7: 10. Steps 8 –9: 8. Step 10 and report: 6. Steps 1 –7 are core. Steps 8 –10 are on the drop list.

---

<a id="pdf-page-44"></a>

## PDF page 44

[View source page](../Bimlendra_assignment_v5.pdf#page=44)

### S8a (Dec 28–Jan 1) — Signatures, footprint, members 2b and 4, evaluation cohort

Signatures of members 1, 2a and 3 Question. How do the formulations compare on the same problems, in quality, computation and usability?

- Streams. Take the logged member-1 runs of training IDs 1–5 of each family. Replay each run sample by sample: at every sample each member solves from the logged launch state and scene, with its own shifted warm start from its previous solve on this stream. Its output is not applied. This gives comparisons on identical launch states. Call it stream replay.

- Records. Samples k = 1, 9, …, 153 of these streams.

- Per record and member:

- the first input at counts {1, 2, 4, 8, 16, 32, 60}, from one cap-200 run with stored iterates. Member 2a has a single point: its own cap-1 solve on its own stream, started from its own cap-1 history. Iterate 1 of member 1's run is fresh(1). It is not member 2a (A11). Member 3 has two streams: one with its own cap-1 history, which is the published method and gives a single point, and one with its cap-200 history, which gives the count curve;

- the member's own reference from its stream warm start (A9.2 on its own OCP) and its own error curve;

- its own cold reference and ε\_cold,m (A9.3);

- ε\_cross against member 1's cold reference on the same launch state, and ε\_cross,warm against member 1's warm reference. Tabulate both by basin\_flag (A9.3);

- the usability result of every returned input;

- ε̄ \_m when the member's result is verified converged.

- Runtime. On 50 seeded records per family and member, measure separately capped runs at {1, 2, 4, 8, 16, 32, 60} under the rules of A13 . Store the solver time and the whole-step time. The whole-step time includes the map evaluations of member 3.

- Comparison at equal runtime. Compare ε\_cross of the members at runtimes {0.5, 1, 2, 5, 10, 20} ms by linear interpolation inside each member's measured range. Never extrapolate. Mark interpolated points. Design the rule on runs 1–3. Append it to the campaign file as a minor version before you report on runs 4–5 (A10). Report on runs 4–5. A cap is not a common unit of cost across members.

- Independent closed loops. Training IDs 1–10 of each family with each member alone: member 1 at cap 200, member 2a, member 3 at cap 1 and at cap 200. Outcomes under A9.11.

Footprint and transfer algebra

- Build variants with store\_iterates = false.

- (a) Section sizes .text, .data, .bss from the linker map, for the generated code and for the libraries.

- (b) The bytes returned by the two memory-size functions of A2 , from a short C program.

- (c) The MATLAB working set, as a sanity check only.

- Incremental cost of member m = build {1, m} − build {1}. Count shared libraries once. Member 2a adds no binary.

---

<a id="pdf-page-45"></a>

## PDF page 45

[View source page](../Bimlendra_assignment_v5.pdf#page=45)

- Transfer algebra. Convert converged member-1 plans to flat variables with (A11.4), and converged member-3 plans to physical variables with (A11.1)–(A11.3). For each converted plan report:

- the dynamics residual of the target member: the largest scaled one-step error ‖x\_{i+1} − F\_d(x\_i, u\_i)‖ over the stages;

- the largest scaled constraint violation over all rows;

- the transfer error ‖D\_U⁻¹(u\_cand − u\_target)‖, where u\_target is the target member's own reference input.

- Because the two prediction models differ (A11), expect a nonzero dynamics residual under braking. Report it. No switching runs.

Members 2b and 4

- Implement member 2b (A11). Add its single point per record to the signature tables.

- Implement member 4 (A11) with the corrected estimator. Run all unit tests of A11 first.

- Member 4: closed loops on training IDs 1– 10 of each family, and the streams of the signatures. Report ε\_cross on the stream records only, and only where the rows that member 4 lacks are inactive in member 1's reference.

- Add both to the footprint table and to the constraint-correspondence table.

Evaluation cohort

1. On the first day of this block, rerun v1\_process.m and htf\_analyze.m once on all development data that exist, first batch and expansion. The frozen fit uses this training set. Record its IDs in the datacard. Save the campaign file as campaign\_v2.json. Then send freeze\_manifest.json to the PI (A10).

2. Then generate evaluation IDs 201–220 of each family. Start their closed loops and labels as unattended runs.

3. At the end of the week, run the frozen htf\_analyze.m once. Deliver the tables.

4. Change nothing afterwards. A problem found now goes into the report as a limitation.

Deliverables (Jan 1). signatures.m, the signature tables and figures, members\_constraint\_table.md, memory\_measure.c with its build script and map files, the footprint table, the transfer table, ocp\_member2b.m, ocp\_member4.m, ade.m with its unit tests, freeze\_manifest.json, the evaluation tables, signatures\_report.md.

### S8b (Jan 4–8) — MicroAutoBox III, cross-platform replay, results package

MicroAutoBox III The unit is expected in mid-December with a DC power analyzer. Work in this order.

1. Build. Cross-compile acados for the ARM Cortex-A15 with the dSPACE toolchain: BLASFEO target ARMV7A\_ARM\_CORTEX\_A15, HPIPM, OpenMP off. Build a minimal application that runs one member-1 solve and shows its turnaround time. Write every step in MABX3\_build\_log.md. Stop rule: if the solver does not run on the target by the end of Wednesday, January 6, write down the blocker and go on with the rest of this block.

---

<a id="pdf-page-46"></a>

## PDF page 46

[View source page](../Bimlendra_assignment_v5.pdf#page=46)

2. Port the Gate A application. Controller and load models on two cores. The core with the background threads stays free. Load buffer 16 MB.

3. Replay check. Replay the Gate A library at cap 200. Compare nlp\_iter, activity states and first inputs with a PC replay under the hardware replay convention (A14).

4. Gate A as on SCALEXIO. Fewer than three sessions give a provisional result.

5. Effort-to-power curve. DC power analyzer at the supply, 1 Hz, time-aligned with the task log. The solver task cycles through the 10 library records of the sustained-load test, with the timing variant of

### A14. Points: caps {1, 5, 10, 20} × controller duty {25, 50, 75, 90 %}, and one idle point. That is 17

points, each held for 10 minutes, unattended. The duty is the mean turnaround time divided by the task period. Set it through the task period. "Idle" means the application is loaded and the solver task does not solve. Fit P\_el = P₀ + k·(iterations per second). Report the residuals and the fingerprint.

6. Sustained-load test as on SCALEXIO.

If the unit has not arrived by January 4, write that in your log. Its steps go to the continuation list.

Cross-platform replay

- Take 200 seeded development records, including the Gate A library.

- Replay them at cap 200, under the hardware replay convention (A14), on: the PC with the default build, the PC with the generated code compiled with -O0, SCALEXIO, and MicroAutoBox III if available.

- Report the fraction with identical nlp\_iter, the agreement of activity states, the largest first-input difference relative to ε\_target, and the time ratios with both fingerprints.

- Write data\_representation\_memo.md: iteration counts, activity states and first inputs are treated as hardware-independent within the bounds you measured. Milliseconds always carry a fingerprint.

Results package

- findings\_inventory.md: one entry per result with its figure or table, sample size, split, fingerprint, provisional labels and limits. Development results are marked as such.

- figures/ with captions. Each caption states what is plotted, the split, the denominator and the uncertainty.

- Drafts of INSTALL.md and HANDOVER.md.

- One small data sample and one result that regenerate without dSPACE licences.

Deliverables (Jan 8). The MicroAutoBox III project and reports, or the blocker report. The replay tables and the memo. The findings inventory, the figures and the two drafts.

### S9 (Jan 11–15) — Handover

Purpose. Another researcher must be able to reproduce the software, the datasets, the experiments and the key results without asking you anything. Steps.

1. Monday, January 11 Give the PI the drafts of INSTALL.md and HANDOVER.md, access to the repository and the data archive.

---

<a id="pdf-page-47"></a>

## PDF page 47

[View source page](../Bimlendra_assignment_v5.pdf#page=47)

2. Clean-machine test On a machine that never had your code, follow your own INSTALL.md. Regenerate instance (F2, 17) with its labels, Table 1 of S4 and the footprint table. Fix every instruction that failed. Test the dSPACE parts only where licences exist. Otherwise write the steps as tested on your own machine, and say so.

3. HANDOVER.md It covers:

- a first-reproduction list: one instance with its labels, one table and one figure, each with its command, its expected values and its run time;

- environment and versions;

- a map of the repository;

- how to regenerate every dataset, table and figure, with commands and run times;

- the models and solver configurations as implemented, with every deviation from Part A;

- the logging schema and the label rules, with the label table and the descriptor table of every dataset and the JSON list of descriptor columns (A8);

- every protocol of S3 to S8;

- the ASM interface sheet and the dSPACE projects;

- the manifest of the evaluation data and of the reserved IDs;

- known issues and open items;

- every result file with its script, inputs, date and fingerprint.

4. Recorded walkthroughs repository, closed loop, labels, coupling protocol, Gate A application, ASM model.

5. Data archive Copy everything to the group storage with a checksum manifest.

6. Two live sessions on January 12 and January 14. The PI schedules them with the person he designates. Each ends with that person regenerating one result on another machine. Log the commands, the expected values, the differences and the fixes.

7. Final documents

- A one-page claim map: each claim with its data, code, configuration, uncertainty and limits.

- A continuation list: dropped or unfinished items and the evidence that is missing.

- Your actual time and machine usage.

- A two-page exit summary: what works, what does not, what to do first.

Deliverables HANDOVER.md, INSTALL.md, the walkthrough videos, the checksum manifest, the clean-machine record, the claim map, the continuation list and the exit summary.

End of the assignment. Keep Part A open with every block.
