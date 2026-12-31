# S4 presentation reference: explain the decision before the terminology

Use this guide before drafting or revising presentation slides for this work.
It records the owner's presentation preferences and exact analysis settings so
that basic definitions do not need to be requested repeatedly.

## Presentation rules

- State the plain-language research question before giving H-T/H-F terminology.
- Explain each unfamiliar term on first use. Do not assume the audience knows
  budget, regret, effort price, descriptor, reference, bootstrap or contraction.
- List actual numerical choices. Never say "seven iteration counts" without
  stating **1, 2, 4, 8, 16, 32 and 60 SQP iterations** at first introduction.
- Explain what one row, one plotted point and each axis represent.
- State units and denominators. Distinguish fractions from percentages and
  percentage-point reductions from relative percentage reductions.
- Separate first-step behavior from later-tail behavior; do not call them the
  same quantity. Keep the names qError, qResidual, firstRatio, r2Error and r2Residual.
- Include the family, warm/cold start, target, subset and effort price in a
  result caption. Do not combine results from different cohorts implicitly.
- Give the effect size and its paired interval before a conclusion. Distinguish
  descriptive improvements, intervals excluding zero and practical-effect checks.
- Keep statements factual. Missing fits do not imply failed solves; unknown basin
  flags do not mean no basin change. Model non-improvement is not proof that the
  underlying situation has no effect.
- Apply the pseudocode slide rules below to EVERY algorithm, including rate
  fits, H-T, H-F, timing, state sweeps, controller logic and future methods.
- Introduce one topic per slide. Prefer a compact table/figure plus a clear finding
  over a full Command Window table with unexplained variable names.

## Rules for all pseudocode slides

These rules apply to every requested pseudocode/algorithm slide, not only H-T.

- Default to a version that fits on ONE PowerPoint slide at a readable font size.
- Use approximately 5-6 main steps. This is a writing target, not a reason to omit
  essential conditions or misrepresent the algorithm.
- State the algorithm's purpose in the title. Add a short input/output line only
  when necessary to understand the steps.
- Use plain-language actions and minimal nesting; group repeated cases in one
  opening line rather than duplicating the entire algorithm.
- Combine short plain-language steps with mathematical notation when it makes
  the operation clearer: set membership, assignment, minimization, ratios and
  concise error formulas. Pseudocode should not be words only.
- Define each symbol at first use. Examples include c in {1,2,4,8,16,32,60} for
  the iteration choices, y_hat = f(x) for prediction, and mean(abs(y_hat-y)) for
  MAE. Use the membership symbol in PowerPoint equations when expressing "in".
  Keep notation readable; move long derivations to speaker notes.
- Define unfamiliar terms and list essential numerical choices explicitly. For
  example, list the seven H-F counts rather than saying only "candidate budgets".
- Keep only the equations and eligibility/decision rules needed to understand the
  method. Move code details and extended derivations to speaker notes or backup.
- Put brief parameter/cohort definitions in a footer and a short interpretation
  or main decision rule below the pseudocode when useful. These are general layout
  choices; H-T-specific targets and practical thresholds apply only to H-T.
- Do not make an algorithm fit by reducing the font or making dense paragraphs.
  If essential content still cannot fit, split it into clearly named slides.
- Deliver the slide-ready version first. Supply a detailed research-paper or
  implementation version separately only when requested.
- Check the actual implementation before stating a step. Do not introduce
  unimplemented validation, statistical fitting, solver behavior or guarantees.

The H-T algorithm below is one example of these general rules, not their scope.

## What the two analyses ask

| Analysis | Plain-language question | What is predicted/chosen? |
|---|---|---|
| H-T | Can information about the situation predict the solver iterations needed to reach the target input accuracy? | Required iteration count |
| H-F | Can information about the situation help us choose how many solver iterations to execute? | A count balancing input accuracy and computation |

Rate fits answer a different question: how quickly did input error and solver
residual change within the selected final portion of one recorded warm solve?
H-T/H-F use many frozen launch problems to evaluate predictive models.

## Exact H-F choices: put these on the method slide

**Selectable SQP iteration counts:**

```text
1, 2, 4, 8, 16, 32, 60
```

They are seven possible computation allowances for one frozen optimization problem.
They are not seven MPC prediction horizons, vehicle sampling times or recorded
trajectories. A single recorded iterate history supplies the quality at these
counts in the current offline analysis; this does not mean seven new closed-loop
runs were executed for each launch.

**Iteration 0:** the initial guess. It can appear on an accuracy curve, but it is
not a selectable H-F action.

**Cost assigned to each solver iteration (effort price):**

```text
0.00001, 0.0001, 0.001, 0.01
```

These are analysis tradeoffs in scaled input-error units per SQP iteration, not
measured execution seconds, a steering penalty, or the MPC objective weights.
Higher values penalize computation more strongly.

### Explain the decision cost

For a candidate count c:

```text
Measured decision cost
    = recorded scaled input error at that count
      + cost per iteration * charged iterations
```

If the last usable iterate is L, the measured charged count is min(c,L), and
quality beyond L uses that returned iterate. In the current qualityGrid.m,
status 4 first adjusts the usable endpoint to max(0,n_iter_online-1).

The predictive model does not know L in advance. It chooses the count minimizing:

```text
Predicted decision cost
    = predicted scaled input error + cost per iteration * candidate count
```

The selected count is one of the seven positive choices. The measured comparison
chooses the lowest measured decision cost among those same seven choices.
Ties select the smaller count because the grid is ordered increasingly.

Call it **"best measured choice among the seven counts"**, not an unrestricted
optimal solution or a guaranteed best real-time controller.

## Translate technical names for the audience

| Code/technical term | Slide wording | Explain it as |
|---|---|---|
| Iteration budget | Chosen number of solver iterations | How much computation we allow |
| Effort price / Price | Cost assigned to each solver iteration | Strength of the preference for less computation |
| BudgetMismatchRate | Different choice from the best measured choice (%) | Fraction choosing a different iteration count; multiply the stored fraction by 100 |
| MeanRegret | Average extra decision cost | Selected count's measured decision cost minus the best measured cost |
| DS0 | Scene information | Scene-only predictors |
| DS1 | Scene and launch-state information | DS0 plus information at the controller launch |
| DS2 | Scene, launch state and previous-solve information | DS1 plus solver/history predictors |
| Constant baseline | No situation-dependent information | A prediction derived from training data without scene/state inputs |
| Calibration MAE | Average iteration-prediction error | Average absolute difference between predicted and recorded required counts |
| Ridge regression | Regularized linear prediction model | A linear model with a coefficient-size penalty |
| 95% bootstrap interval | Uncertainty interval from resampling whole trajectories | Keeps solves from one trajectory grouped while resampling |
| PracticalEffect | Improvement meets the declared size and uncertainty checks | Not a PI hypothesis verdict |
| Degenerate price flag | One iteration count dominates the measured choices | More than 90% of calibration rows choose that same count |

The H-T constant baseline predicts the training median required count. The H-F
constant predicts the training mean log-quality separately at each candidate count.
They are not the same constant model. H-F uses constant, DS0 and DS1; the current
H-F implementation does not fit DS2.

### A small regret example

Suppose the best measured count has cost 0.020. A model chooses a different count
whose measured cost is 0.021:

```text
Different count? Yes -> mismatch = 1 for this solve.
Extra decision cost = 0.021 - 0.020 = 0.001.
```

A different count can perform almost as well. Therefore report both mismatch and
extra cost; mismatch alone cannot describe how harmful the difference is.
The extra cost is not a physical collision cost or the MPC objective J.

## H-T settings and interpretation

- Primary target: l_needed. Iteration zero is allowed.
- Secondary target: l_needed_plus. Uses the positive-iteration definition.
- Target input-error threshold: 0.01 in the declared scaled first-input error.
- Hard subset: l_needed_plus >= 2, including when the target is l_needed.
- Exact, finite labels and common finite DS2 predictors are used for H-T model
  comparisons; activity must be verified when the column is supplied.
- Train on training instances; report errors on calibration instances. Five-fold
  penalty selection groups by instance, not by randomly splitting solve rows.
- MAE uses unrounded predictions, in SQP iterations. Smaller is better.
- Adjacent comparisons: constant -> DS0, DS0 -> DS1, DS1 -> DS2.
- Reduction = previous model's MAE - next model's MAE. Positive means improvement.
- Practical-effect threshold = max(0.25 iteration, 10% of previous model's MAE).
  The mean reduction must meet that threshold and the interval must be positive.
- Paired trajectory bootstrap: 2000 resamples, seed 20261116. Do not describe the
  bootstrap as 2000 new experiments or independent vehicle simulations.

An interval crossing zero does not establish the sign of the improvement under
this comparison. A positive interval can still accompany an effect too small to
meet the practical threshold. These statements must remain separate.

## Slide-ready H-T pseudocode

**Slide title: H-T Analysis: Predicting Required SQP Iterations**

```text
FOR warm/cold starts, both targets, and full/hard subsets:

  1. Select exact labels with complete, verified predictors.
     Keep the same records for all models.

  2. Separate training and calibration instances.

  3. Fit prediction models:
       Constant: training median.
       DS0-DS2: ridge regression; select regularization
       using five-fold cross-validation by instance.

  4. Predict calibration iteration counts without rounding.

  5. Compute MAE and paired improvements:
       Constant -> DS0 -> DS1 -> DS2.
       Obtain 95% intervals using trajectory bootstrap.

  6. Report errors, uncertainty, sample counts and exclusions.
```

**Below the algorithm:** Practical improvement requires MAE reduction >=
max(0.25 iterations, 10% of comparator MAE), with the entire 95% interval above zero.

**Slide footer:** Targets: l_needed, l_needed_plus. Hard subset: l_needed_plus >= 2.

**Speaker notes:** MAE means mean absolute prediction error, in SQP iterations.
Use 2000 trajectory-bootstrap resamples with seed 20261116. "Verified" refers to
activity evidence when supplied; all models use the common finite DS2 cohort.
The full procedural details remain in the H-T settings section above.

## Rate-fit slide reference

A fit uses a consecutive tail ending at min(L,60), or min(L-1,60) for status 4.
It excludes iteration zero and requires at least four points with finite error
above 1e-12, finite positive residual, and the same finite recorded obstacle code.
This is not a check that every constraint has the same activity state.

Natural-log least-squares lines estimate tail factors qError and qResidual.
A factor 0.2 means approximately 20% of the preceding value remains per tail
iteration (80% reduction). A factor above 1 means growth over the fitted tail.
R-squared describes the log-linear fit on that window, not unseen-data accuracy.

firstRatio = eps_1 / eps_0 measures only the initial-to-first-iterate reduction.
Its summary may include solves without a valid tail; paired scatter plots must
use rows where both quantities exist and are positive.

### Explain one point on each plot

- qError versus qResidual: x is the fitted input-error factor, y is the fitted
  residual factor for the same solve. Below equality means the residual contracts
  more strongly than input error; above equality means input error contracts more.
- qError versus firstRatio: x is the fitted later-tail factor, y is the first-step
  error ratio. Below equality means the first iteration reduces input error more
  strongly; above equality means later-tail iterations do.

Example: (qError,firstRatio) = (0.20,0.10) means about 80% tail reduction per
iteration versus 90% first-step reduction. This point is below equality. Neither
coordinate gives the absolute error magnitude.

Excluded fits remain in availability/exclusion tables. Zero residual cannot be
logged; positive error at or below 1e-12 fails the explicit threshold. Neither
condition establishes solver failure. Check solver status separately.

## Recommended slide order

1. Research questions: required iteration prediction versus effort selection.
2. Information/model/evaluation: DS0/DS1/DS2, baseline, instance splits, uncertainty.
3. H-T primary calibration MAE: warm and cold rows, full eligible cohort.
4. H-T paired reductions and practical effects; hard/secondary results as support.
5. H-F decision: list all seven counts, all four prices and the cost definition.
6. H-F results: extra decision cost and different-choice fraction across all prices.
7. Findings, data exclusions and Family 1 scope.

Introduce "regret" only after explaining "average extra decision cost". Keep the
technical name in parentheses or speaker notes if needed for research traceability.

## Result snapshot supplied on 2026-12-28 (not a live report)

The owner supplied these numbers from htf_analyze. Check current saved outputs
before copying them into a final presentation; reruns can change values/cohorts.

| H-T primary full cohort | Constant MAE | DS0 | DS1 | DS2 |
|---|---:|---:|---:|---:|
| Warm (127 calibration rows) | 0.37008 | 0.46826 | 0.46581 | 0.40297 |
| Cold (106 calibration rows) | 1.1415 | 1.2083 | 1.0616 | 0.77255 |

- Warm: the constant has the lowest observed MAE. No adjacent improvement meets
  the practical-effect rule on the full warm cohort.
- Cold: DS1 -> DS2 reduces MAE by 0.28906 iterations, interval [0.13725,0.44128],
  and passes the 0.25 practical threshold. The approximately 32% reduction of DS2
  versus the constant is descriptive; this is not that adjacent comparison's CI.
- Cold hard subset: DS0 -> DS1 passes the practical-effect rule; DS1 -> DS2 does not.

H-F example: Family 1, warm starts, price 0.01, 247 calibration rows:

| Information used | Different-choice fraction (%) | Average extra decision cost |
|---|---:|---:|
| No situation-dependent predictors | 42.915 | 0.026093 |
| Scene information | 36.437 | 0.010066 |
| Scene and launch-state information | 12.551 | 0.0026393 |

DS0 -> DS1: mismatch decreases by 23.887 percentage points, interval
[14.567,33.865] percentage points; extra cost decreases by 0.0074266, interval
[0.0037504,0.011723]. This example does not establish improvement at every price.
Show all prices elsewhere; at warm price 0.001, observed DS1 regret exceeds DS0.

No supplied H-F price has the >90% measured-choice dominance flag. Unknown basin
flags and excluded descriptor rows must be reported honestly. Current results are
Family 1 development evidence, not F2-F4, pooled, evaluation or target deployment
validation. A16 hypothesis verdicts belong to the PI.

## Where to retrieve current numbers

- [Processing table dictionary](processing/README.md): table/field purposes,
  producer runners and consumers.
- [Plotting guide](plotting/README.md): rate-fit paired plots and inclusion masks.
- [Regeneration guide](HOWTO_regenerate_v1.md): execution order and provenance.
- [Assignment requirements](../../docs/references/requirements.md): A16 and S4.
- Current saved results: S4/F1/state_dependence/a16_summary*.csv and ht/hf tables.
- Rate results: S4/F1/rate_fits/rate_fits*.csv, through ecu.io.dataRoot().

Redisplay saved A16 results without refitting:

```matlab
saved = ecu.s4.support.readArtifact(fullfile(ecu.io.dataRoot(), ...
    "S4","F1","state_dependence","htf_analysis.mat"));
summary = ecu.s4.processing.summarizeStateDependence(saved);
```

## Box-plot preference

Use standard box plots: median, interquartile-range box, 1.5 x IQR whiskers and
outlier markers. Do not overlay every sample as scatter points or add mean
diamonds unless explicitly requested. This applies to H-T prediction-error plots.

## Preserve plotted coordinates

Do not introduce jitter or positional offsets to separate overlapping points or
conditions unless explicitly requested. Plot recorded problem IDs and other
coordinates at their actual values; distinguish conditions using colors/markers.
