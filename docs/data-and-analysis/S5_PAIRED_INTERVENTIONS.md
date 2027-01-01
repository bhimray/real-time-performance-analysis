# S5 paired interventions: purpose, mathematics and analysis protocol

**Scope:** Assignment Version 5, S5 paired interventions (pp. 36–38), with A6 and A9.1–A9.8. Prepared 2026-12-31. This is a requirements-based experimental guide, not a report of measured S5 results.

> [!NOTE]
> **Research question:** Does computation spent on one NMPC solve change the computation needed by subsequent solves? Separate transmission through optimizer memory from transmission through the applied control and plant state.

## 1. Purpose and contribution to the research

S4 asks whether the difficulty of an individual solve depends on its state and initialization. S5 asks whether solving that problem more accurately changes the difficulty of future problems. The distinction matters if computational demand is endogenous: today's computation can change tomorrow's warm start and trajectory.

A useful conceptual model is

$$
\text{effort at }k \longrightarrow
\begin{cases}
\text{returned plan}\longrightarrow\text{next initial guess},\\
\text{returned input}\longrightarrow\text{next launch state}
\end{cases}
\longrightarrow\text{effort needed at }k+1.
$$

Possible outcomes are all scientifically meaningful:

- More effort now reduces later required iterations: a computational investment with a future benefit.
- More effort now increases later iterations: optimization difficulty is not necessarily monotone in solution quality.
- No detectable difference: independent per-solve effort models may be adequate over the tested conditions.
- Different reference branches: the intervention changes which maneuver is found, so an iteration difference cannot be interpreted as coupling to one common target.

These are hypotheses, not desired results to manufacture. The assignment explicitly accepts a zero median; the PI assigns the coupling category.

> [!IMPORTANT]
> **S5 uses ideal A6 timing.** Every solve is assumed to finish within its period, and its result is applied at the next sample. These experiments do not measure computation-induced deadline misses, RTOS overruns or variable command delay. A hardware timing study is separate. An earlier conversational suggestion that S5 directly measures the delay/computation tradeoff was too broad.

## 2. Vocabulary: the indices refer to different things

| Symbol/term | Meaning | Example |
|---|---|---|
| Family F | A scenario category, F1–F4 | F1 straight-road family |
| Training instance/run ID r | One seeded scenario realization and its complete logged trajectory | F1, training ID 7 |
| Recording | The saved evidence of that run, including configuration and start policy | Its raw/readable files and replay evidence |
| Sample k | A controller time step within a run, not an optimizer iteration | k=40 means t=40 Ts; at Ts=0.05 s, t=2 s |
| job(k) | The OCP solve launched at sample k | Its launch state predicts the state at k+1 |
| Record q | A frozen replay snapshot for a selected job within a particular run | (F1, run 7, k=40, start policy, build identity) |
| c | Maximum allowed outer SQP iterations for a solve: the cap | c=4 |
| ell | Index/count of an actually executed outer SQP iteration | ell=0 is the initial guess; ell=1 is after one update |
| L_c | Actual executed outer iterations when cap c is used | L_4 can be 2 if convergence occurs early |
| z_c | Full returned solver iterate from a run with cap c | All stage states, inputs and the relevant dual/slack arrays |
| u_c | First input extracted from z_c | Physical [Fx,Fy,Mz], with solver-unit conversion tracked |
| N | Prediction horizon length in shooting intervals | Assignment N=60; not 60 optimizer iterations |
| Stratum | A subgroup defined before interventions | Obstacle-not-inactive, at least 3 logged iterations |
| Anchor | The comparison run with cap 200 for the same record | z_200, u_200, L_200 |

**Three independent axes:**

```text
Scenario/run axis:    F1/run1   F1/run2 ... F4/run20
Time axis within run: k=0 -> 1 -> ... -> 40 -> ... -> 159
Iteration axis/job:   z^(0) -> z^(1) -> z^(2) -> ... -> z^(L)
Horizon axis/iterate: stage i=0 -> 1 -> ... -> N
```

Changing c does not move k forward. It reruns the same selected problem with a different iteration budget. Moving from k to k+1 creates a new problem. Advancing stage i moves along a predicted trajectory inside one problem.

A cap is a ceiling, not a mandatory iteration count:

$$0\le L_c\le c.$$

SQP iterations and inner QP iterations are different. The latter are solver diagnostics and must not be called ell.

### What exactly is one replay record?

A record is not just one scalar or a filename. It must reconstruct the selected solve: measured state and frozen speed, launch state, already-applied input, stage parameters/references/bounds, exact initial guess, solver options, full warm-start state, sample/run identity and usability/history information. Preserve the original run, start policy and build identity. The reference is a numerical solution of this frozen OCP, not the road reference path.

Training IDs 1–20 supply the source trajectories. S5 selects 20 **records per family**, not one record from every training run and not every sample of every run. Several selected records can belong to one run, which matters for uncertainty estimation.

## 3. Selection and stratification

Candidate sample indices are

$$\mathcal K=\{8,16,24,\ldots,144\},\qquad |\mathcal K|=18.$$

For 20 full training runs, that gives up to 360 candidate snapshots per family before missing data or early termination. Use a stored random seed to draw the requested records from these candidates.

| Stratum | Logged solve at k, before intervention | Records/family | Why include it? |
|---|---|---:|---|
| Obstacle-engaged | At least one obstacle row is not inactive, and logged solve took at least 3 iterations | 8 | Tests cases involving obstacle geometry/activity |
| Obstacle-inactive | All obstacle rows inactive, and logged solve took at least 3 iterations | 8 | Tests difficult cases without obstacle engagement |
| Easy controls | Logged solve took at most 2 iterations | 4 | Checks that nonbinding caps reproduce the anchor |

“Strat” abbreviates **stratum**; “strata” is plural. Select without duplicating a record, freeze the selection before intervention, and save the seed, candidate identities and shortfalls. If a stratum has fewer records, take all available and report the shortage. Forty records per family is optional if time permits.

A9.8 activity uses the scaled constraint margin g and slack:

- violated: g < -1e-4, or slack > 1e-6;
- at_bound: |g| <= 1e-4 and slack <= 1e-6;
- inactive: g > 1e-4 and slack <= 1e-6.

For an obstacle, take the worst state over its stage rows: violated > at_bound > inactive. Missing/invalid activity is not evidence of inactivity. These are properties of the **logged** solve; do not reassign strata using intervention results.

## 4. Anchor, binding and returned plans

For each frozen record q, rerun job(k) with

$$\mathcal C=\{1,2,4,8,16,200\}.$$

All cap runs start from the same frozen replay initialization and OCP data. Independently reset before every cap; do not initialize cap 4 from the result of cap 2.

Let the deterministic solver sequence from that initialization be z^(0), z^(1), ... . Then

$$z_c=z^{(L_c)},\qquad u_c=\pi_0(z_c),$$

where pi_0 extracts the first physical control. **c is an integer budget; z_c is a large vector/structured plan.** They are not quantities of the same kind.

The cap-200 solve is the anchor. It is not automatically a converged reference: store its status and L_200. If it does not converge, label the record “cap200 anchor” and report it separately rather than using it as a clean converged anchor.

Binding is defined per record–cap pair:

$$B(q,c)=\mathbf1\{L_{200}(q)>c\}.$$

Example with L_200=7:

| Prior cap c | 1 | 2 | 4 | 8 | 16 | 200 |
|---|---:|---:|---:|---:|---:|---:|
| Binding? | yes | yes | yes | no | no | no |

A nonbinding cap permits the solver to reach its normal stopping point. Under reproducible prefix execution, z_c=z_200 and the intervention has no effect. Verify rather than assume this numerical identity. An easy logged solve is a control candidate; the rebuilt L_200 is what defines binding.

Binding does not guarantee a large control difference or future effect. It says only that the cap truncates the anchor's optimization path. A cap-1 result can still be usable; a capped result need not be converged. Conversely, reject unusable results explicitly and count the ineligible (q,c) pairs.

## 5. A6 timeline: why the experiment holds x(k+1) fixed

Write F_p for the plant one-period map and F_m for the RK4 prediction map. Under A6,

$$x(k+1)=F_p(x(k),u(k)),$$

$$\hat x_{k+1|k}=F_m(x(k),u(k);v_x(k)).$$

Job(k) computes a candidate for application at k+1. Consequently, changing its cap cannot retroactively change x(k+1): that state was reached with the already-applied u(k).

```mermaid
flowchart LR
  A[Sample k: apply existing u k] --> B[Plant reaches logged x k+1]
  A --> C[Run job k with cap c]
  C --> D[Return z_c and first input u_c]
  B --> E[Sample k+1: apply chosen input]
  D --> E
  E --> F[Predict launch state for job k+1]
  D --> G[Choose shifted warm start]
  F --> H[Solve job k+1]
  G --> H
```

At k+1, job(k+1)'s launch state predicts k+2:

$$\hat x_{k+2|k+1}=F_m(x(k+1),u(k+1);v_x(k+1)).$$

This is where the applied input affects the next optimization problem. Keep the frozen speed, obstacle prediction times and stage data consistent with the assignment; do not accidentally change the scene with the prior cap.

## 6. Three variants isolate the two transmission paths

Let W_c=shift(z_c) and W_A=shift(z_200), with the exact A6 shift and the new stage-0 launch state overwritten appropriately. Define

$$\chi_A=F_m(x(k+1),u_{200};v_x(k+1)),\qquad
\chi_c=F_m(x(k+1),u_c;v_x(k+1)).$$

| Variant | Applied input at k+1 | Next launch state | Next warm start | Interpretation |
|---|---|---|---|---|
| Optimizer-only, primary | u_200 | chi_A | W_c | Change optimizer memory while holding the physical-input path fixed |
| Plant-only | u_c | chi_c | W_A | Change applied input/launch state while holding the inherited plan fixed |
| Joint | u_c | chi_c | W_c | Let both paths respond, as they would together |
| Anchor, c=200 | u_200 | chi_A | W_A | Common baseline |

Each job(k+1) is run with cap 200 and stored iterates. Only the explicitly defined sustained interventions below use a smaller cap at later jobs.

```mermaid
flowchart TD
  C[Prior cap c] --> Z[Returned plan z_c]
  Z --> W[Shifted optimizer memory]
  Z --> U[First applied input u_c]
  U --> X[Predicted next launch state]
  W --> L[Effort needed in next job]
  X --> L
```

The three variants are paired: they share record q, prior cap c and the common baseline. Their differences are not correlations between unrelated runs. They are controlled counterfactual interventions on replayed jobs.

**Do not assume additivity:** joint effect need not equal optimizer-only plus plant-only. Nonlinear constraints, different active sets and branches create interactions. An exploratory interaction contrast can be reported when the counts are exact and the reference comparison is appropriate:

$$I_c=\Delta_c^{joint}-\Delta_c^{optimizer}-\Delta_c^{plant}.$$

This contrast is a suggested diagnostic, not an extra required S5 statistic and not a general decomposition theorem.

At job(k+1), F1–F4 obstacle predictions depend only on time and must match across variants. Frozen speed and envelope bounds must also match because the measured x(k+1) is common. At propagated jobs k+2 and k+3, states, speeds and resulting bounds may differ.

## 7. Stored iterates, references and the 60-iteration label window

**Stored iterates** means saving the sequence of full optimization iterates, not just the final plan or residual table:

$$z^{(0)},z^{(1)},\ldots,z^{(L)},\qquad
u^{(\ell)}=\pi_0(z^{(\ell)}).$$

Store enough state/input/dual/slack information for replay, reference refinement, activity and label calculations. Preserve solver statistics and the indexing map. One final x_pred/u_pred trajectory does not provide the full optimization history; it contains horizon stages of only one iterate.

For each newly constructed job(k+1), obtain its **own** A9.2 reference R, first control u_ref and objective J_ref. A cap-200 return is an input to that procedure, not automatically the final reference. A9.2 refines the last iterate if converged; otherwise it uses the prescribed reference-from-start/continuation route and retains resolved/unresolved and branch flags. Do not introduce arbitrary per-record solver fallback choices.

With physical controls,

$$D_U=\operatorname{diag}(9000,9000,6000),\qquad
\epsilon(\ell)=\left\|D_U^{-1}(u^{(\ell)}-u_{ref})\right\|_2.$$

If inputs are stored normalized, compare those directly; do not divide by D_U twice. Epsilon is an input distance, not objective loss. Use the A9.3 inst/external distinction according to reference-branch evidence.

The target is epsilon_target=0.01. A9.5 defines

$$\ell_{needed}=\min\{\ell\in\{0,\ldots,\min(L,60)\}:\epsilon(\ell)\le0.01\},$$

$$\ell^+_{needed}=\min\{\ell\in\{1,\ldots,\min(L,60)\}:\epsilon(\ell)\le0.01\}.$$

The primary count allows an already-good initial guess to score 0. The secondary count excludes zero to characterize required positive work. A9.5 has the special convention that convergence at iterate 0 with epsilon(0)<=0.01 gives an exact secondary count of 1.

> [!IMPORTANT]
> **200, 60 and N=60 refer to different things.** Cap 200 permits convergence/reference work. Labels inspect only iterates 0 through 60, or fewer if the online run stopped earlier. N=60 is the assignment's prediction horizon. The label window is the same A9.5 convention used by S3b, not a new S5 definition. A run taking 90 iterations does not receive an exact label 90 from this window.

| Label status | Meaning | Example |
|---|---|---|
| exact | Valid reference, every earlier iterate observed, first hit observed | First hit at ell=4 |
| lower_bound | No hit through last observed iterate b; store b as the bound | No hit through 60 means ell_needed > 60, not ell_needed=60 |
| unresolved | Reference unresolved, initial iterate missing, or unusable content | Cannot establish a valid count |

Record the prescribed no-hit reasons (limit60, stopped_converged, stopped_min_step, stopped_failed). Never pad unexecuted iterates by copying the final point. A hit can occur before an eventual cap stop, and later deterioration does not erase the first hit. Store returned-input quality separately.

## 8. Why the same-reference test is essential

There are **two distinct comparisons**:

1. For a given (q,c,variant), measure each iterate against that job's own reference to obtain its labels.
2. Compare that reference against the reference for (q,200,the same variant) to decide how to interpret the difference in counts.

Let u_ref,c^v and u_ref,A^v denote these reference first inputs. S5 calls them the same reference when

$$d_{ref}=\|D_U^{-1}(u_{ref,c}^v-u_{ref,A}^v)\|_2\le10^{-6}$$

**and all recorded obstacle passing sides agree**. Also store J_ref,c^v-J_ref,A^v; S5 does not add an objective-difference threshold to this same-reference rule.

A9.6 determines each passing side at the first predicted stage reaching/passing the obstacle station: +1 for left, -1 otherwise, or 0 if the plan never reaches it within the horizon. Use that definition rather than a visual guess.

Why both tests?

- Similar first inputs alone do not establish the same eventual passing maneuver.
- Matching sides alone do not imply the same local first-input target.
- If both references agree operationally, an iteration difference is stronger evidence that initialization/trajectory coupling changes the work needed to reach a comparable target.
- If references differ, the count difference mixes optimization effort and a changed solution target. Keep it, but report it separately; S5 says it is not a measure of coupling.

The 1e-6 tolerance is a tight dimensionless comparison, not “one micro-newton.” For a single differing force component it corresponds to 0.009 N; for a single moment component, 0.006 N m. With multiple components the Euclidean norm applies jointly. It is not proof that entire trajectories, objectives or all active sets are identical.

## 9. Required experiment sequence, with a numerical example

For each selected record:

1. Restore the complete replay and run the cap-200 anchor. Record status, usability, z_200, u_200 and L_200.
2. Independently restore the same replay for each other cap. Save z_c, u_c, status and usability. Mark binding using L_200>c; count unusable pairs and nonconverged anchors.
3. Keep logged x(k+1) common. Construct the three variants using the table above.
4. Run each next job with cap 200, preserving iterates. Build its A9.2 reference and A9.5 labels.
5. Save each variant's own-reference quality and compare its reference to its c=200 counterpart.
6. Continue optimizer-only and joint variants with cap 200 to obtain labels for jobs k+2 and k+3. From sample k+2 onward, each variant applies its own usable results.
7. On a seeded half of the records, perform the sustained joint interventions described below.
8. Apply A6 hold after unusable later results; flag the affected variant and retain failure evidence.

**Illustrative numbers only, not measurements:** suppose q=(F1,run7,k40), L_200=7. With c=2 the pair is binding. Suppose all relevant references match and the next-job primary counts are:

| Prior cap | Optimizer-only | Plant-only | Joint |
|---|---:|---:|---:|
| 200 | 3 | 3 | 3 |
| 2 | 6 | 4 | 8 |
| Difference | +3 | +1 | +5 |

Truncating the prior solve increased next-job effort by 3 iterations through memory alone, by 1 through the plant-input path, and by 5 jointly. This example exhibits nonadditivity. If joint instead required 2 iterations, its difference would be -1 and S5 requires showing that case's full curves. Negative differences are not automatically an error.

### Propagation versus sustained intervention

| Experiment | Cap at job k | Cap at job k+1 | Cap at job k+2 | What is measured? |
|---|---|---|---|---|
| Single intervention and propagation | c | 200 | 200 | Labels at k+1, k+2, k+3 for optimizer-only and joint |
| Two consecutive joint interventions | c | c | 200 | Label at k+2 |
| Three consecutive joint interventions | c | c | c, then 200 at k+3 | Label at k+3 |

Propagation asks whether a one-time change persists. Sustained intervention asks whether repeated truncation accumulates or changes that effect. Save the seeded half-selection and the exact cap sequence.

## 10. What coupling_process.m must calculate

This is a proposed transparent processing contract for the assignment-named script. It reads saved intervention evidence; it should not secretly launch new solves while aggregating statistics.

### 10.1 Join paired rows by identity

A useful result key is `(family, source_run, record_k, prior_cap, variant, job_offset, intervention_pattern)`. Keep the start policy and build identity in the campaign metadata. Each non-anchor row joins to the c=200 counterpart for the same record, variant, offset and compatible intervention pattern.

For each c in {1,2,4,8,16} and variant v, the primary immediate contrast is

$$\Delta_{q,c}^{v}=\ell_{needed}(q,c,v,k+1)-\ell_{needed}(q,200,v,k+1).$$

Compute Delta-plus with the secondary count. Positive means truncating the previous solve made the next solve need more iterations; negative means fewer. Do not compare against c itself or subtract the iteration count of job(k).

Also calculate

$$d_u=\|D_U^{-1}(u_c-u_{200})\|_2,$$

$$\Delta\epsilon_0=\epsilon_{q,c}^{v}(0)-\epsilon_{q,200}^{v}(0),$$

and the change in executed iterations to status 0 where both actually converge. Preserve “cap”/failure status rather than inventing a convergence iteration.

### 10.2 Preserve censored and unresolved counts

S5 categories are:

- **Resolved difference:** both counts exact.
- **Bounded difference:** one count is a lower bound, with usable bound information.
- **Unresolved difference:** otherwise; retain the underlying statuses, including cases with two lower bounds.

For conservative calculations, represent an exact count a by [a,a], and a lower bound b by [b+1,infinity] for an integer hitting count. An unresolved count has no established finite upper bound. A generic interval subtraction is

$$[a_l,a_u]-[b_l,b_u]=[a_l-b_u,\ a_u-b_l].$$

Example: first count >60 and anchor exact 4 implies Delta>56 (integer minimum 57). Both counts >60 do not identify the sign. Do not drop such cases and then present the resolved-only result as complete evidence.

For a possible Delta interval [d_l,d_u], the minimum possible absolute difference is 0 if the interval includes 0, otherwise the smaller endpoint magnitude. The maximum is the larger endpoint magnitude, possibly infinity. Use these recordwise possibilities to form the required conservative median range. If its upper end is unbounded, print “no finite upper end.” This range is a censoring sensitivity range, distinct from the bootstrap confidence interval.

### 10.3 Required reporting groups

For every prior cap, report the statistics three ways:

1. All eligible pairs.
2. Binding pairs.
3. Binding pairs with the same reference.

Within each, report per family, per stratum and pooled. Show denominators, nonconverged anchors, unusable/ineligible pairs, missing evidence and reference mismatches. For binding share, state the denominator explicitly; for example binding eligible pairs / eligible pairs with a converged anchor, alongside the full selection/exclusion counts.

Required statistics are:

- Counts of resolved, bounded and unresolved differences.
- Number of nonzero resolved differences and fraction with Delta<0, with the applicable denominator; flag sign-known bounded cases separately rather than calling an unknown sign zero.
- Median resolved |Delta| and its A9.1 bootstrap interval.
- Conservative median range accounting for bounded/unresolved differences.
- Changes in epsilon(0) and iterations to status 0 versus d_u, v_x and d_1 (the assignment's first-obstacle distance descriptor; preserve its defined convention).
- Propagation tables for k+1,k+2,k+3 and sustained-intervention tables.
- Every Delta<0 case with its full quality/residual curves and reference/branch information.
- A separate table of different-reference pairs.

These stratified proportions describe the selected 8/8/4 design. They are not automatically population estimates for all driving samples; do not call the pooled stratum-weighted result a natural driving frequency without a justified weighting analysis.

### 10.4 Bootstrap correctly

A9.1 specifies **paired bootstrap over trajectories**, 2000 resamples, seed 20261116, 95% percentile interval using the 50th and 1950th sorted resample statistics. Resample source training trajectories and carry all their selected records, caps and variants together. Do not bootstrap individual rows independently. Multiple snapshots from one trajectory and the repeated cap/variant rows are dependent.

For a family-specific summary, cluster by its training trajectory. For pooled summaries preserve family identities and document the pooling/resampling convention; do not silently treat F1/run7 and F2/run7 as the same trajectory. Keep comparisons paired within each resample and report the number of represented trajectories. Do not invent bootstrap values for resamples with no eligible resolved observations; record and report that condition.

## 11. Visual report: figures that answer the questions

| Figure | Suggested visual | Question answered |
|---|---|---|
| Protocol | Two-path causal diagram and timeline above | What is actually being changed? |
| Binding | Cap on x-axis, binding share on y-axis, split by stratum | Did the treatment actually truncate anything? |
| Primary effect | Signed Delta distributions by cap and variant, zero line | Does less effort now increase or decrease later effort? |
| Magnitude | Median absolute Delta with bootstrap interval; conservative range separate | How large and how certain is the effect? |
| Reference audit | Same/different/unresolved reference counts | Are we comparing comparable solution targets? |
| Quality curves | epsilon(ell) against ell, initial iterate marked, target=0.01 | Why did hitting counts change? |
| Mechanism | Delta-epsilon(0) and convergence-iteration changes versus d_u, speed and d_1 | When is transmission stronger? |
| Persistence | Offset 1/2/3 versus effect, separate variants | Does a one-time perturbation persist? |
| Repetition | Single, two-step and three-step joint interventions | Does repeated truncation accumulate? |
| Counterexamples | Full curves for every negative Delta | Can less prior effort help the next solve? |

Use separate panels for eligible, binding and binding/same-reference cohorts. Show sample counts directly. Plot input quality and residual diagnostics separately: they are not interchangeable measures.

## 12. Evidence storage and reproducibility

Suggested layout under the sole configured `ecu.io.dataRoot()`:

```text
S5/paired_interventions/
  selection/                 seeded record identities, strata, selection shortfalls
  protocol/                  cap/variant definitions, options and build fingerprints
  records/<record_identity>/ prior solves, next-job iterates/references/labels
  tables/                    paired effects, exclusions, propagation, sustained results
  figures/                   analysis graphics
  reports/                   coupling_report.md
```

This layout is a recommendation, not an implemented new storage API. Use existing project storage helpers. Store project/data-root-relative paths; keep raw recordings intact. Large numerical evidence stays in the scientific-data root, not in this documentation commit.

For traceability retain source recording/checksum, family/instance/split/start/k/t, model/build/options identity, selection and bootstrap seeds, cap sequence, activity classification, statuses/usability/hold flags, exact counts and bounds, reference route and branch flags, scaled input differences, passing sides and objective differences.

## 13. Which platform: MATLAB PC, VEOS or SCALEXIO?

**The paired interventions can be performed offline on a PC. SCALEXIO is not required for this numerical experiment.** Use the reference prediction/plant setup and exact A6 timeline so that controlled changes remain interpretable. Native MATLAB/acados replay is a natural implementation; VEOS is not required merely to execute offline solves.

- Replay and reference/label generation are offline numerical tasks.
- Propagation requires actually advancing the prescribed plant with each variant's applied inputs. It cannot use the original logged future states after the variants diverge.
- The separate fixed-cap closed-loop study uses complete trajectories under each cap, also with ideal A6 timing.
- The separate ASM check may use Simulink on the PC or VEOS. S5 explicitly states that it makes no real-time claim.
- SCALEXIO is needed for a claim specifically about target execution/timing, not to establish these S5 coupling effects. Keep cross-platform numerical differences visible if multiple platforms are used.

### Fixed-cap loops are supporting evidence, not the same experiment

Run training IDs 1–10 of each family with fixed caps 1,2,4,8: 4 families x 10 IDs x 4 caps = 160 runs, plus cap-200 comparison trajectories on the same IDs. Label using S3b tools. Compare label distributions, returned-input epsilon, and A9.11 outcomes.

A9.11 reports completion/collision/stop/run-off/software failure and event times, post-failure fraction, observed duration and J_cl. Compare cost only for paired runs both controllers completed. Never rank a shorter failed run as better because it accumulated less cost. These loops visit different states and must be reported separately from the paired interventions.

## 14. Current project applicability and acceptance checks

As inspected on 2026-12-31, `workflows/runS5.m` is an evidence/status entry point (`ecu.project.blockReport("S5")`), not the end-to-end paired-intervention protocol. This document does not claim `coupling_protocol.m` or `coupling_process.m` has been implemented or scientifically validated.

The current branch is `feature/ocp-six-state-normalized-inputs`. The baseline register records source corrections for six states, normalized inputs, group slack weights and condensing15, while retaining N40 and other deviations. Old five-state recordings and compiled binaries are not migrated by source changes. S5 results need a single identified campaign/build contract; do not mix old recordings and a new solver as though they describe the same frozen problem.

Before collecting results, verify:

- Replay and cap-prefix agreement from identical full initializations.
- A6 next-sample application, launch prediction, shift, usability and hold semantics for the selected backend.
- Source/build/data compatibility, dimensions, normalized-versus-physical input units, horizon and constraint geometry.
- Common logged x(k+1), next-job scene, frozen speed and envelope data across immediate variants.
- Nonbinding caps reproduce the anchor.
- The joint c=200 case reproduces the dataset label at k+1, as explicitly required by S5. If that label is absent, prepare it with the same label definitions; do not match a neighboring sample instead.
- Reference routes, iteration-zero capture, the 0–60 window and censoring are preserved.
- Failure counts and same-reference tests are explicit; no invented results or silently removed difficult cases.

> [!WARNING]
> These are prerequisites for a valid experiment, not authorization to silently alter the selected controller. If the retained baseline is used, label results as that baseline and disclose deviations from Version 5. Full assignment-conformance claims require resolving the relevant documented deviations first.

## 15. Deliverables and defensible conclusions

S5 explicitly asks for `coupling_protocol.m`, `coupling_process.m`, tables, figures and `coupling_report.md`. The first executes and records controlled experiments; the second converts saved evidence into paired statistics. This explanatory guide is preparation for those deliverables, not a replacement for them.

A defensible result statement would take the following form, populated only after measurement:

> Among [n] binding, same-reference pairs from [m] trajectories, truncating the prior solve at c=[...] changed the next-job required iteration count by [...]. The optimizer-only and plant-only interventions showed [...], while the joint effect was [...]. [Counts] were bounded/unresolved, [share] changed reference, and the propagation/sustained tests showed [...].

This connects the observed effect to its mechanism, uncertainty and limits. It does not claim a universal best cap, real-time safety, or superiority based only on successful examples.

## Sources

- [S5: paired interventions and fixed-cap loops](../references/requirements.md#pdf-page-36), PDF pp. 36–38; see also the explicit [protocol on page 37](../references/requirements.md#pdf-page-37).
- [A6 timeline, A9 references/labels/activity and A9.11 outcomes](../references/requirements.md); original [Version 5 PDF](../Bimlendra_assignment_v5.pdf).
- [Current baseline and deviations](../references/implementation-baseline-and-deviations.md).
- [Project storage and reproduction](REPRODUCING_RESULTS.md).

**Verification for this document:** checked the S5 protocol against A6 and A9.1–A9.8/A9.11 and the current baseline register. No solver run, simulation, dataset regeneration or model edit was performed for this report.
