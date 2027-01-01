I recommend implementing S5 as a **separate offline experimental pipeline that reuses our existing S3b replay, reference and labeling functions**. We should separate data preparation, solver execution, statistical analysis and plotting so that we can repeat any analysis without rerunning thousands of solver calls.

The primary objective is to establish whether computational effort at one sampling instant influences computational requirements at subsequent sampling instants.

## 1. Overall implementation architecture

```mermaid
flowchart TD
    A[Existing S4 training trajectories] --> B[Prepare and validate replay records]
    B --> C[Stratified record selection]
    C --> D[Run prior cap interventions]
    D --> E[Optimizer-only]
    D --> F[Plant-only]
    D --> G[Joint]
    E --> H[Reference and label computation]
    F --> H
    G --> H
    H --> I[Propagation and sustained interventions]
    I --> J[Save experimental results]
    J --> K[Statistical analysis]
    K --> L[Publication-quality figures]
    K --> M[Tables and research conclusions]

    style A fill:#dbeafe,color:#111
    style C fill:#fef3c7,color:#111
    style D fill:#fed7aa,color:#111
    style J fill:#dcfce7,color:#111
    style K fill:#e9d5ff,color:#111
```

We will organize implementation into seven phases.

| Phase | Task | Requires solver execution? |
|---|---|---|
| 1 | Validate existing recordings and configuration | No |
| 2 | Select and freeze intervention records | No |
| 3 | Run prior-cap interventions | Yes |
| 4 | Run variants, references and labels | Yes |
| 5 | Propagation and sustained interventions | Yes |
| 6 | Statistical processing | No |
| 7 | Plotting and reporting | No |

---

## 2. Phase 1 — Identify what data we already have

This is where we should start.

I checked our current S4 workflow. There is an important difference between the S4 label samples and the S5 intervention samples.

| Property | S4 | S5 paired interventions |
|---|---|---|
| Training IDs | 1–20 | 1–20 |
| Calibration IDs | 151–160 | Excluded |
| Sample indices | 1, 9, 17, …, 153 | 8, 16, 24, …, 144 |
| Samples per complete trajectory | 20 | 18 candidates |
| Selection | All available label samples | Stratified random selection |
| Purpose | Characterize solver difficulty | Measure coupling between solves |

### Why these sample indices are particularly useful

Consider the following timeline.

```text
Controller sample k

       8     9    10    11          16    17    18    19
       │     │     │     │           │     │     │     │
       ●─────●─────●─────●───────────●─────●─────●─────●
       │     │     │     │           │     │
       │     │     │     └─ k+3      │     └─ Existing S4 label
       │     │     └─────── k+2      └─────── S5 intervention
       │     └───────────── Existing S4 label
       └─────────────────── S5 intervention
```

Mathematically,

\[
\mathcal K_{S4}=\{1,9,17,\ldots,153\}
\]

\[
\mathcal K_{S5}=\{8,16,24,\ldots,144\}
\]

Therefore,

\[
k\in\mathcal K_{S5}
\quad\Longrightarrow\quad
k+1\in\mathcal K_{S4}
\]

This allows us to use the existing S4 labels at \(k+1\) to validate our S5 anchor experiment.

> [!IMPORTANT]
> We need the full recording history to reconstruct job \(k\). The S4 label table alone is insufficient because it contains selected samples. We should first investigate whether our existing readable recordings contain all the required intermediate samples and replay information.

### Required signals

| Data | Purpose |
|---|---|
| Measured state \(x(k)\) | Reconstruct the original plant condition |
| Measured state \(x(k+1)\) | Common state for all intervention variants |
| Launch state | Reconstruct the exact optimization problem |
| Applied input \(u(k)\) | Preserve A6 timeline |
| Stage parameters \(P\) | Reconstruct obstacle and road predictions |
| Initial state trajectory | Restore warm start |
| Initial input trajectory | Restore warm start |
| Multipliers and slacks | Restore complete optimizer memory |
| Solver status | Determine convergence and usability |
| SQP iteration count | Determine strata and binding |
| Obstacle activity | Stratified selection |
| Reference and bounds | Reconstruct identical OCP |
| Configuration and build identity | Ensure reproducibility |

> [!WARNING]
> Our current branch has six-state normalized-input source changes while retaining N=40. Historical five-state recordings require a compatibility check. We must establish whether the recordings and solver belong to the same numerical configuration before using them together. The assignment specifies N=60.

---

## 3. Phase 2 — Prepare and freeze intervention records

I propose using the logged warm-start training trajectories as the primary cohort. Cold-start studies remain separate unless the assignment or PI specifies otherwise.

### Number of experiments

For one family,

\[
20\text{ training trajectories}\times18\text{ candidate samples}
=360\text{ candidate records}
\]

Across four families,

\[
4\times360=1440\text{ candidate records}
\]

From these, we select the required strata.

| Stratum | F1 | F2 | F3 | F4 | Total |
|---|---:|---:|---:|---:|---:|
| Obstacle engaged, iterations ≥ 3 | 8 | 8 | 8 | 8 | 32 |
| Obstacle inactive, iterations ≥ 3 | 8 | 8 | 8 | 8 | 32 |
| Easy controls, iterations ≤ 2 | 4 | 4 | 4 | 4 | 16 |
| **Total** | **20** | **20** | **20** | **20** | **80** |

These are target counts, subject to recording availability.

### Proposed selection table

`selected_records.csv`

| RecordID | Family | Instance | k | Time_s | LoggedIterations | ObstacleState | Stratum | Sustained |
|---|---|---:|---:|---:|---:|---|---|---|
| F1_0003_k008 | F1 | 3 | 8 | 0.40 | 5 | at_bound | engaged | true |
| F1_0007_k040 | F1 | 7 | 40 | 2.00 | 7 | inactive | inactive | false |
| F1_0012_k080 | F1 | 12 | 80 | 4.00 | 2 | inactive | control | true |

*Illustrative data.*

We should save both the complete candidate table and selected-record table.

- `candidate_records.csv` contains all candidate samples and eligibility.
- `selected_records.csv` contains the frozen selection.
- `selected_records.mat` contains complete replay information or verified relative references to it.
- `selection_summary.csv` documents missing samples and stratum shortages.

Once selected, these records remain fixed throughout the experiment.

---

## 4. Phase 3 — Execute prior-cap experiments

For each selected record, solve the same optimization problem independently using

\[
c\in\{1,2,4,8,16,200\}
\]

```mermaid
flowchart TD
    A[Frozen replay record at k] --> B[Cap 1]
    A --> C[Cap 2]
    A --> D[Cap 4]
    A --> E[Cap 8]
    A --> F[Cap 16]
    A --> G[Cap 200]

    B --> H[Save returned plans and inputs]
    C --> H
    D --> H
    E --> H
    F --> H
    G --> H

    style G fill:#bbf7d0,color:#111
    style A fill:#dbeafe,color:#111
```

For 80 selected records,

\[
80\times6=480
\]

prior-cap solver calls.

Each call must restore the same original initial guess.

### What we save

`prior_cap_results.csv`

| RecordID | Cap | Iterations | Status | Usable | Binding | Fx | Fy | Mz | InputDistance |
|---|---:|---:|---:|---|---|---:|---:|---:|---:|
| F1_0007_k040 | 1 | 1 | 2 | true | true | 100 | 2300 | 800 | 0.120 |
| F1_0007_k040 | 2 | 2 | 2 | true | true | 120 | 2600 | 840 | 0.085 |
| F1_0007_k040 | 4 | 4 | 2 | true | true | 145 | 3100 | 890 | 0.021 |
| F1_0007_k040 | 8 | 7 | 0 | true | false | 150 | 3280 | 900 | 0 |
| F1_0007_k040 | 16 | 7 | 0 | true | false | 150 | 3280 | 900 | 0 |
| F1_0007_k040 | 200 | 7 | 0 | true | false | 150 | 3280 | 900 | 0 |

*Illustrative values only. Input distances would be computed from full-precision controls.*

Binding is calculated using

\[
B_c=
\begin{cases}
1,&L_{200}>c\\
0,&L_{200}\leq c
\end{cases}
\]

The complete returned plan \(z_c\) will be stored in MAT files because it contains multidimensional arrays.

---

## 5. Phase 4 — Execute the three coupling variants

This is the core of the research.

For every eligible prior cap, construct three different problems at \(k+1\).

| | Optimizer-only | Plant-only | Joint |
|---|---|---|---|
| Measured state | \(x(k+1)\) | \(x(k+1)\) | \(x(k+1)\) |
| Applied input | \(u_{200}\) | \(u_c\) | \(u_c\) |
| Warm start | \(\operatorname{shift}(z_c)\) | \(\operatorname{shift}(z_{200})\) | \(\operatorname{shift}(z_c)\) |
| Evaluation cap | 200 | 200 | 200 |
| Reference | Own reference | Own reference | Own reference |
| Label window | 0–60 | 0–60 | 0–60 |

For the full cohort,

\[
80\times6\times3=1440
\]

immediate variant evaluations before exclusions or verified reuse of identical anchor cases. Reference computations require additional solver calls.

### Proposed results table

`intervention_results.csv`

| RecordID | Cap | Variant | Offset | L_needed | L_needed_plus | Eps0 | RefStatus | SameRef |
|---|---:|---|---:|---:|---:|---:|---|---|
| F1_0007_k040 | 2 | optimizer | 1 | 6 | 6 | 0.120 | resolved | true |
| F1_0007_k040 | 2 | plant | 1 | 4 | 4 | 0.080 | resolved | true |
| F1_0007_k040 | 2 | joint | 1 | 8 | 8 | 0.140 | resolved | true |
| F1_0007_k040 | 200 | optimizer | 1 | 3 | 3 | 0.052 | resolved | true |

*Illustrative data.*

Additional columns should include:

- Both hitting-count statuses and no-hit reasons.
- Reference first inputs and objective.
- Reference distance and objective difference.
- Passing sides.
- Solver status and actual iteration count.
- Branch and reference route.
- Usability and hold flags.
- Obstacle distance, velocity and activity.
- Binding and eligibility.

### Saving complete convergence curves

I recommend saving a separate long-format table.

`iteration_curves.csv`

| RecordID | PriorCap | Variant | Offset | Iteration | Epsilon | Rdiag | ObstacleState |
|---|---:|---|---:|---:|---:|---:|---|
| F1_0007_k040 | 2 | joint | 1 | 0 | 0.140 | 4.20 | violated |
| F1_0007_k040 | 2 | joint | 1 | 1 | 0.092 | 1.85 | violated |
| F1_0007_k040 | 2 | joint | 1 | 2 | 0.051 | 0.70 | at_bound |
| F1_0007_k040 | 2 | joint | 1 | 3 | 0.018 | 0.12 | at_bound |

This makes plotting straightforward.

```matlab
% Extract the joint intervention convergence curve for one record.
rows = curves.RecordID == "F1_0007_k040" & ...
       curves.PriorCap == 2 & ...
       curves.Variant == "joint" & ...
       curves.Offset == 1;

% Plot input error against the executed SQP iteration.
semilogy(curves.Iteration(rows), curves.Epsilon(rows));
yline(0.01, '--r', 'Quality target');
```

We should preserve full solver iterates separately in MAT files and retain the existing S3b label definitions.

---

## 6. Phase 5 — Propagation and sustained interventions

We need to investigate how long the influence of a previous computation persists.

### Propagation experiment

| Job | \(k\) | \(k+1\) | \(k+2\) | \(k+3\) |
|---|---:|---:|---:|---:|
| Cap | \(c\) | 200 | 200 | 200 |
| Measure label | — | Yes | Yes | Yes |

Required for optimizer-only and joint variants.

### Sustained intervention experiment

| Experiment | \(k\) | \(k+1\) | \(k+2\) | \(k+3\) |
|---|---:|---:|---:|---:|
| Single | \(c\) | 200 | 200 | 200 |
| Two consecutive | \(c\) | \(c\) | **200** | — |
| Three consecutive | \(c\) | \(c\) | \(c\) | **200** |

The sustained experiments use the joint variant on a seeded half of the selected records.

> [!IMPORTANT]
> After the variants diverge, we must propagate each variant's own plant state using its own applied inputs. Reusing the original recorded plant states at \(k+2\) and \(k+3\) would invalidate the plant-coupling analysis.

---

## 7. Proposed MATLAB code organization

I suggest keeping the same general organization as S4, with individual functions responsible for individual operations.

```text
scripts/s5/
│
├── README.md
├── s5_config.m
│
├── preparation/
│   ├── run_validate_recordings.m
│   └── run_select_records.m
│
├── experiments/
│   ├── coupling_protocol.m
│   ├── run_propagation.m
│   └── run_sustained.m
│
├── processing/
│   ├── coupling_process.m
│   └── run_generate_tables.m
│
└── plotting/
    └── run_plot_coupling.m
```

Reusable functions:

```text
src/+ecu/+s5/
│
├── +preparation/
│   ├── validateRecordings.m
│   ├── buildCandidateTable.m
│   ├── classifyStratum.m
│   └── selectRecords.m
│
├── +experiment/
│   ├── runPriorCaps.m
│   ├── buildVariant.m
│   ├── evaluateJob.m
│   ├── propagateVariant.m
│   └── runSustained.m
│
├── +analysis/
│   ├── compareReferences.m
│   ├── computeDifferences.m
│   ├── computeBounds.m
│   ├── summarizeCoupling.m
│   └── bootstrapMedian.m
│
└── +plotting/
    ├── plotBindingShare.m
    ├── plotCouplingEffect.m
    ├── plotConvergenceCurves.m
    ├── plotPropagation.m
    ├── plotSustained.m
    └── plotNegativeCases.m
```

Existing S3b mathematical functions should be reused wherever their interfaces and numerical configuration are compatible.

We should avoid duplicating reference computation, label calculation, activity classification and warm-start logic.

---

## 8. How we should save results

This is the most important architectural decision for making later analysis convenient.

I recommend **one MAT file per selected intervention record, combined scalar tables for analysis, and separate files for publication figures.**

```text
data/S5/
│
├── paired_interventions/
│   │
│   ├── configuration/
│   │   └── campaign.mat
│   │
│   ├── selection/
│   │   ├── candidate_records.csv
│   │   ├── selected_records.csv
│   │   ├── selected_records.mat
│   │   └── selection_summary.csv
│   │
│   ├── records/
│   │   ├── F1/
│   │   │   ├── F1_0003_k008.mat
│   │   │   ├── F1_0007_k040.mat
│   │   │   └── ...
│   │   ├── F2/
│   │   ├── F3/
│   │   └── F4/
│   │
│   ├── tables/
│   │   ├── prior_cap_results.csv
│   │   ├── intervention_results.csv
│   │   ├── iteration_curves.csv
│   │   ├── paired_differences.csv
│   │   ├── reference_mismatches.csv
│   │   ├── propagation_results.csv
│   │   ├── sustained_results.csv
│   │   ├── exclusions.csv
│   │   └── coupling_dataset.mat
│   │
│   ├── statistics/
│   │   ├── binding_summary.csv
│   │   ├── coupling_summary.csv
│   │   ├── bootstrap_results.mat
│   │   └── conservative_bounds.csv
│   │
│   ├── figures/
│   │   ├── binding/
│   │   ├── coupling/
│   │   ├── propagation/
│   │   ├── sustained/
│   │   └── negative_cases/
│   │
│   └── reports/
│       └── coupling_report.md
│
└── fixed_cap_loops/
```

All paths should resolve through `ecu.io.dataRoot()`.

### Structure inside each record MAT file

```matlab
record
    .Identity
    .Configuration
    .Replay
    .Selection
    .PriorCaps
    .Interventions
    .Propagation
    .Sustained
    .Validation
    .ExecutionStatus
```

For example,

```matlab
record.PriorCaps(2).Cap
record.PriorCaps(2).Iterations
record.PriorCaps(2).Solution
record.PriorCaps(2).FirstInput
record.PriorCaps(2).Usable
record.PriorCaps(2).Binding
```

The aggregated dataset should be accessible with one load operation.

```matlab
% Load all processed S5 results for analysis.
file = fullfile(ecu.io.dataRoot(), ...
    "S5", "paired_interventions", ...
    "tables", "coupling_dataset.mat");

data = load(file);

% Access the individual analysis tables.
prior       = data.PriorCaps;
results     = data.Interventions;
differences = data.Differences;
curves      = data.Curves;
propagation = data.Propagation;
sustained   = data.Sustained;
```

### Resume and recomputation

Every record should have a saved execution status.

| Status | Meaning |
|---|---|
| `pending` | Experiment has not started |
| `partial` | Some required experiments remain |
| `complete` | All required experiments have been processed |
| `blocked` | Missing or incompatible evidence prevents execution |
| `failed` | Unexpected execution error |

A scientifically valid solver failure should be retained as an experimental outcome.

If MATLAB crashes after processing 65 records, the next run should resume with the remaining work. Completed records should be reused only when their input identity and configuration match.

---

## 9. Phase 6 — Statistical analysis

The primary quantity is

\[
\boxed{
\Delta_c^v=
\ell_{\mathrm{needed},c}^{v}
-
\ell_{\mathrm{needed},200}^{v}
}
\]

where \(v\) represents the intervention variant.

| Result | Interpretation |
|---|---|
| \(\Delta>0\) | Reducing previous computation increases subsequent required effort |
| \(\Delta=0\) | No observed change in required iterations |
| \(\Delta<0\) | Reducing previous computation decreases subsequent required effort |

We also calculate

\[
\Delta_c^{+,v}=
\ell_{\mathrm{needed},c}^{+,v}
-
\ell_{\mathrm{needed},200}^{+,v}
\]

### Statistical groups

Every analysis must be performed for three cohorts.

```mermaid
flowchart TD
    A[All eligible pairs] --> B[Binding pairs]
    B --> C[Binding pairs with same reference]
    B --> D[Different-reference pairs]
    B --> E[Unresolved references]

    style A fill:#dbeafe,color:#111
    style B fill:#fef3c7,color:#111
    style C fill:#bbf7d0,color:#111
    style D fill:#fecaca,color:#111
```

The binding and same-reference cohort provides the clearest evidence for the coupling mechanism.

### Proposed final statistics table

| Cap | Variant | Eligible | Binding | SameRef | Median absolute Δ | 95% CI | Negative Δ |
|---|---|---:|---:|---:|---:|---|---:|
| 1 | Optimizer | — | — | — | — | — | — |
| 1 | Plant | — | — | — | — | — | — |
| 1 | Joint | — | — | — | — | — | — |
| 2 | Optimizer | — | — | — | — | — | — |
| 2 | Plant | — | — | — | — | — | — |
| 2 | Joint | — | — | — | — | — | — |

Additionally, we must report resolved, bounded and unresolved counts, conservative median intervals, propagation and reference mismatch statistics.

The bootstrap will use the prescribed 2,000 paired trajectory resamples with seed `20261116`.

---

## 10. Phase 7 — Figures for the paper

I would prioritize the following figures.

| Figure | X-axis | Y-axis | Research purpose |
|---|---|---|---|
| 1. Binding probability | Prior cap | Binding fraction | Establish whether caps affect solves |
| 2. Coupling magnitude | Prior cap | Median absolute Δ | Quantify coupling strength |
| 3. Signed coupling distribution | Prior cap | Δ | Identify beneficial and adverse effects |
| 4. Warm-start degradation | Input difference | Change in \(\epsilon(0)\) | Explain optimizer memory |
| 5. Convergence curves | SQP iteration | Input error | Explain individual mechanisms |
| 6. Propagation | \(k+1,k+2,k+3\) | Coupling magnitude | Determine persistence |
| 7. Sustained intervention | Consecutive truncations | Coupling magnitude | Determine accumulation |
| 8. Reference changes | Prior cap | Reference mismatch fraction | Identify maneuver changes |
| 9. State dependency | Speed or obstacle distance | Coupling magnitude | Connect S5 with S4 |

Each figure should be individually callable, support configurable labels and be exportable as PDF, PNG and MATLAB FIG.

---

## 11. Recommended implementation order

I would proceed incrementally.

| Milestone | Scope | Acceptance criterion |
|---|---|---|
| **M1** | Audit existing F1 recordings | Determine replay compatibility and actual candidate coverage |
| **M2** | Record selection | Reproducible 8/8/4 selection or documented shortfalls |
| **M3** | One record, six caps | Verify anchor, binding and nonbinding equality |
| **M4** | One record, three variants | Verify initial guesses, launch states and references |
| **M5** | Anchor validation | Joint cap-200 reproduces the existing \(k+1\) label |
| **M6** | Full F1 paired experiment | All selected records processed with explicit outcomes |
| **M7** | Propagation and sustained experiments | Verify independent plant evolution and A6 holds |
| **M8** | Statistical processing | Reproducible tables and bootstrap results |
| **M9** | Publication figures | Generate figures entirely from saved results |
| **M10** | Extend to F2–F4 | Complete the required cross-family analysis |

**My recommendation is to start with M1.** Before writing the coupling solver workflow, we need to establish exactly which existing recordings can reconstruct the complete optimization problem, particularly the warm-start multipliers, slacks, launch state and normalized inputs.

If our existing recordings contain compatible evidence, we can substantially reduce acquisition work. Otherwise, we can identify precisely what needs to be recorded again.

No files have been modified in this planning step.
