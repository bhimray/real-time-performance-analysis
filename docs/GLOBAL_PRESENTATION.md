# Analysis of SQP Convergence, Iteration Requirements and Real-Time Execution on dSPACE SCALEXIO

**Bimlendra Ray** · Project presentation · In progress

This file tracks the research presentation through project completion. The initial edition follows all 54 pages of *State dependence.pdf*, including the appendix. Page IDs refer to PDF order because the printed slide numbers skip some values. The editable copy condenses wording and restores equation formatting. Expand any original page to check the exact wording, data and layout.

## Study index

Pages|Study
---|---
1–3|[Introduction and experimental setup](#p01)
4–8|[Warm and cold initialization](#p04)
9–11|[Solution consistency](#p09)
12–17|[Driving conditions and constraint activity](#p12)
18–24|[Convergence rates](#p18)
25–31|[Predicting iteration counts (H-T)](#p25)
32–34|[Choosing an iteration count (H-F)](#p32)
35–38|[State perturbations](#p35)
39–49|[SCALEXIO timing (S6)](#p39)
50–54|[Appendix and model definitions](#p50)

## Progress and review

- **S4** Family 1 development results cover initialization, solution consistency, activity, convergence, prediction and the state sweep. Keep conclusions scoped to the observed cases.
- **S6 Gate A** The comparison is a preliminary dry run. The zero-load task and a controller-only build are different conditions. Multi-day confirmation remains open.
- **S6 Gate B′** Three 25-minute runs completed without overruns at 121 ms. Temperature was unavailable. Report early versus late performance only.

### Check before the next presentation

- **Page 27** The opening line uses ℓ⁺ > 2 and the footnote uses ℓ⁺ ≥ 2. Use the inclusive condition for the hard subset.
- **Page 29** The sign describes change in prediction error, not a change in the number of iterations actually needed.
- **Pages 28 and 52** The appendix titled H-F contains H-T results and different MAEs. Keep both versions visible until the appendix is reconciled with the saved analysis.
- **Page 38** The pooled averages use matched neighboring comparisons. A difference can contribute more than once. The two step sizes have different units.
- **Pages 46–49** Early and late intervals are [1, 3) and [20, 25) elapsed minutes. Throughput uses 10-second windows.

### Updating this file

After each milestone, revise the affected editable slides and their conclusions, link the supporting run or analysis, and add a dated entry below. Keep original page references unchanged. Give new slides distinct IDs. Explain new terms on first use and distinguish preliminary results from verified findings.

[Presentation guide](../scripts/s4/PRESENTATION_GUIDE.md) · [Requirements](references/requirements.md) · [S6 protocol](../scripts/s6/gateBprime_protocol.m)

### Change history

- 2026-12-31 · Initial import of pages 1–54 from State dependence.pdf, including six appendix pages.

Source PDF SHA-256 `d0999edefb5714d4a3113f133f36fd435f58e9277e3b29bbafb78b9b5842cbe1`

---

## Introduction and experimental setup

<a id="p01"></a>

### 01 · Analysis of SQP Convergence, Iteration Requirements and Real-Time Execution on dSPACE SCALEXIO

Bimlendra Ray

<details>
<summary>Original PDF page 1</summary>

![Page 1 — Analysis of SQP Convergence, Iteration Requirements and Real-Time Execution on dSPACE SCALEXIO](global-slides/page-01.png)

</details>

<a id="p02"></a>

### 02 · Objectives

- Why Study the Computational Effort of NMPC?
- Nonlinear Model Predictive Control (NMPC) solves an optimization problem at every control update.
- The computational effort varies with vehicle state, initialization, and constraint activity.
- A fixed iteration limit may result in unnecessary computation or insufficient solution quality.
- Exceeding the sampling period can delay the application of control commands.
- Research motivation
- Can we determine how much computation is required for a given driving situation?
- Research Questions
- How does initialization affect the required number of iterations?
- Do warm and cold starts converge to consistent solutions?
- How does vehicle state influence solver convergence?
- Can the required number of iterations be predicted?
- Can we select an iteration count that balances solution quality and computational effort?
- Can the controller satisfy real-time execution requirements?

<details>
<summary>Original PDF page 2</summary>

![Page 2 — Objectives](global-slides/page-02.png)

</details>

<a id="p03"></a>

### 03 · Experimental Setup

|Parameter|Configuration|
|---|---|
|Application|Vehicle collision avoidance|
|Controller|Nonlinear Model Predictive Control (NMPC)|
|Optimization solver|acados|
|Optimization algorithm|Sequential Quadratic Programming (SQP)|
|Prediction horizon|40 intervals|
|Sampling period|50 ms|
|Real-time platform|dSPACE SCALEXIO|
|Scenario|Family 1|
|Training / calibration instances|20 / 10|
|Selected optimization problems|822|
|Initialization|Warm and cold|
|Maximum offline iterations|60|

<details>
<summary>Original PDF page 3</summary>

![Page 3 — Experimental Setup](global-slides/page-03.png)

</details>

---

## Warm and cold initialization

<a id="p04"></a>

### 04 · Initialization Strategies

Compare the SQP iterations needed to achieve the same solution quality.

|Warm start|Cold start|
|---|---|
|Uses the previous available solution|Uses a predefined initial guess|
|Shifts the previous predicted trajectory|Independent of earlier solutions|
|Uses information from previous updates|Provides a consistent baseline|

<details>
<summary>Original PDF page 4</summary>

![Page 4 — Initialization Strategies](global-slides/page-04.png)

</details>

<a id="p05"></a>

### 05 · Definition of Required Iterations

How many iterations are required? Compare the current first control input with the reference input.

- Scaled error ε(ℓ) = ‖D⁻¹(u(ℓ) − u_ref)‖₂, with D = diag(9000, 9000, 6000).
- Required count ℓ_needed = min {ℓ ≥ 0 such that ε(ℓ) ≤ 0.01}.
- Positive count ℓ_needed⁺ = min {ℓ ≥ 1 such that ε(ℓ) ≤ 0.01}.

Iteration zero is the initial guess. The positive definition requires at least one SQP iteration.

<details>
<summary>Original PDF page 5</summary>

![Page 5 — Definition of Required Iterations](global-slides/page-05.png)

</details>

<a id="p06"></a>

### 06 · Required Iteration Distribution

Warm vs. cold start. The (+) columns require at least one iteration.

|Statistic|Warm|Warm (+)|Cold|Cold (+)|
|---|---|---|---|---|
|Total problems|822|822|822|822|
|Determined counts|694|694|644|644|
|Initial guess meets target (stage 0 input)|5.11%|0%|0%|0%|
|Median|1|1|2|2|
|90th percentile|2|2|5|5|
|Maximum|7|7|21|21|

Warm initialization reduced the median and upper end of the distribution. The median, 90th percentile and maximum use only cases with a known first hit.

<details>
<summary>Original PDF page 6</summary>

![Page 6 — Required Iteration Distribution](global-slides/page-06.png)

</details>

<a id="p07"></a>

### 07 · Availability of Required Iteration Counts

How frequently could the required count be determined?

|Outcome|Warm|Cold|
|---|---|---|
|Count determined|694 (84.4%)|644 (78.3%)|
|Target missed throughout observed iterations|3 (0.4%)|13 (1.6%)|
|Undetermined|125 (15.2%)|165 (20.1%)|
|Of the misses, reached the 60-iteration limit|2|7|
|Of the misses, converged before meeting the target|1|6|

Warm starts yielded 50 more determined counts. The solver can meet its residual stopping criterion before reaching the reference-input accuracy target.

<details>
<summary>Original PDF page 7</summary>

![Page 7 — Availability of Required Iteration Counts](global-slides/page-07.png)

</details>

<a id="p08"></a>

### 08 · Warm Initialization Reduces Required Computational Effort

- Median required iterations decrease from 2 to 1.
- The 90th percentile decreases from 5 to 2 iterations.
- For 5.11% of warm-start problems, the initial guess already satisfies the accuracy criterion.
- The maximum observed required count decreases from 21 to 7.

<details>
<summary>Original PDF page 8</summary>

![Page 8 — Warm Initialization Reduces Required Computational Effort](global-slides/page-08.png)

</details>

---

## Solution consistency

<a id="p09"></a>

### 09 · Solution Consistency Study

Do Warm and Cold Starts Converge to the Same Solution?  
- Nonlinear optimization problems may converge to different local solutions depending on initialization.
- The comparison considers:
- Difference between reference control inputs.
- Difference in objective function values.
- Differences in obstacle-passing decisions.

Basin flag  
- An indicator identify substantial differences between the warm-start and cold-start reference solutions for the same optimization problem.
Warm/cold reference solutions are flagged as different if any condition holds  
- Scaled first-control-input difference > 0.05
- Different passing side for either obstacle
- Cost difference > 1% of the larger absolute reference cost

<details>
<summary>Original PDF page 9</summary>

![Page 9 — Solution Consistency Study](global-slides/page-09.png)

</details>

<a id="p10"></a>

### 10 · Solution Consistency Results

|Solution branch|Warm|Cold|
|---|---|---|
|Same branch established|681 (82.8%)|633 (77.0%)|
|Established through continuation|9 (1.1%)|6 (0.7%)|
|Undetermined|132 (16.1%)|183 (22.3%)|

|Paired warm–cold basin comparison|Problems|
|---|---|
|Substantial difference detected|12 (1.5%)|
|No substantial difference detected|640 (77.9%)|
|Comparison unavailable|170 (20.7%)|

<details>
<summary>Original PDF page 10</summary>

![Page 10 — Solution Consistency Results](global-slides/page-10.png)

</details>

<a id="p11"></a>

### 11 · Conclusion: Solution Consistency

Chang, W. (2017). Resource-Aware Automotive Control Systems Design. Doctoral dissertation, Technical University of   
Munich.  
Initialization Occasionally Changes the Obtained Solution  
- Reference solutions could be compared for 652 optimization problems.
- Among these, 640 problems showed no substantial solution difference.
- Only 12 of the 652 comparable problems exhibited a substantial difference.
- Solution consistency remains undetermined for 170 problems.
Conclusion  
- Warm and cold starts produced consistent reference solutions in approximately 98.2% of comparable problems.

<details>
<summary>Original PDF page 11</summary>

![Page 11 — Conclusion: Solution Consistency](global-slides/page-11.png)

</details>

---

## Driving conditions and constraint activity

<a id="p12"></a>

### 12 · Influence of Driving Conditions on Solver Effort

Does the driving situation affect required SQP iterations? Identify conditions associated with higher computational effort.

|Quantity|Physical interpretation|
|---|---|
|Longitudinal velocity|Current vehicle speed|
|Obstacle distance|Proximity to the first obstacle|
|Active or violated constraints|Count at or beyond their limits|
|Scaled state prediction error|Difference between previously predicted and observed vehicle states|

<details>
<summary>Original PDF page 12</summary>

![Page 12 — Influence of Driving Conditions on Solver Effort](global-slides/page-12.png)

</details>

<a id="p13"></a>

### 13 · Required SQP Iterations Across Driving Conditions

- Each point represents an individual optimization problem.
- Blue and orange represent warm and cold initialization, respectively.
- Solid lines represent the running median of required iterations.
- Data are combined across 30 Family 1 instances.

<details>
<summary>Original PDF page 13</summary>

![Page 13 — Required SQP Iterations Across Driving Conditions](global-slides/page-13.png)

</details>

<a id="p14"></a>

### 14 · Required SQP Iterations Across Driving Conditions

|Available observations|Warm|Cold|
|---|---|---|
|Velocity|694|644|
|Obstacle distance|694|644|
|Constraint activity|694|644|
|State prediction error|378|328|

Continuous variables use a nominal running median window of 21 observations.

<details>
<summary>Original PDF page 14</summary>

![Page 14 — Required SQP Iterations Across Driving Conditions](global-slides/page-14.png)

</details>

<a id="p15"></a>

### 15 · Constraint Activity and SQP Iterations Over Time

- Lines represent the actual number of executed SQP iterations.
- Purple bands indicate changes in constraint activity.
- Darker bands indicate a larger number of changed constraints.

<details>
<summary>Original PDF page 15</summary>

![Page 15 — Constraint Activity and SQP Iterations Over Time](global-slides/page-15.png)

</details>

<a id="p16"></a>

### 16 · Constraint classification

|State|Interpretation|
|---|---|
|Inactive|Constraint satisfied with sufficient margin|
|At bound|At or near its limit|
|Violated|Exceeds its limit|

An activity change occurs when a constraint changes classification between consecutive solves.

<details>
<summary>Original PDF page 16</summary>

![Page 16 — Constraint classification](global-slides/page-16.png)

</details>

<a id="p17"></a>

### 17 · Conclusion: State and Constraint Activity

|Statistic|Result|
|---|---|
|Simulation runs|10|
|Solver executions analyzed|1,120|
|Consecutive comparisons|1,110|
|Comparisons with activity changes|424|
|Activity-change frequency|38.2%|

Constraint activity changed in more than one-third of comparisons. Warm and cold starts differed in overall iteration requirements. A controlled perturbation study can isolate changes in individual vehicle states.

<details>
<summary>Original PDF page 17</summary>

![Page 17 — Conclusion: State and Constraint Activity](global-slides/page-17.png)

</details>

---

## Convergence rates

<a id="p18"></a>

### 18 · Solver Convergence Behavior

How quickly does the solution improve with each SQP iteration?

|Quantity|Interpretation|
|---|---|
|Control input error ε|Difference between current and reference control inputs|
|Optimality residual r|Extent to which optimization conditions remain unsatisfied|

- Quantify the error reduction per iteration.
- Compare the first step with subsequent convergence.
- Investigate whether residuals reflect control input accuracy.

<details>
<summary>Original PDF page 18</summary>

![Page 18 — Solver Convergence Behavior](global-slides/page-18.png)

</details>

<a id="p19"></a>

### 19 · Input Error with SQP Iteration: warm

- Input error with sqp iterations is shown for the 20 selected samples from warm start
- Reference input is used to compute the error for the frozen samples
- Input difference is scaled before computing the error
- Error drops below target, 0.01, after few iterations

<details>
<summary>Original PDF page 19</summary>

![Page 19 — Input Error with SQP Iteration: warm](global-slides/page-19.png)

</details>

<a id="p20"></a>

### 20 · Input Error with SQP Iteration: cold

- Input error with sqp iterations is shown for the 20 selected samples from cold start data
- Reference input is used to compute the error for the frozen samples
- Input difference is scaled before computing the error
- Error drops below target, 0.01, after few iterations

<details>
<summary>Original PDF page 20</summary>

![Page 20 — Input Error with SQP Iteration: cold](global-slides/page-20.png)

</details>

<a id="p21"></a>

### 21 · Estimation of Convergence Rates

Assume approximately geometric convergence over the selected final iterations.

- ε(ℓ) ≈ Cε qε^ℓ and r(ℓ) ≈ Cr qr^ℓ.
- ln ε(ℓ) = ln Cε + ℓ ln qε and ln r(ℓ) = ln Cr + ℓ ln qr.
- Estimate slopes bε and br by linear least squares. Then qε = exp(bε) and qr = exp(br).

|Contraction factor|Interpretation|
|---|---|
|0.1|90% reduction per iteration|
|0.5|50% reduction per iteration|
|1|No reduction|
|Above 1|Increasing error|

<details>
<summary>Original PDF page 21</summary>

![Page 21 — Estimation of Convergence Rates](global-slides/page-21.png)

</details>

<a id="p22"></a>

### 22 · Convergence Rate Estimation Procedure

Algorithm — Warm-Start Convergence Analysis  
Input: Error and residual histories from 822 warm-start optimization problems.  
1. Select the final consecutive iterations with unchanged obstacle activity.
2. Exclude iteration zero and retain ε > 10⁻¹² and r > 0.
3. Require at least four valid consecutive iterations.
4. Fit linear regression to ln(ε) and ln(r) against iteration number.
5. Compute contraction factors and goodness of fit (R²).
6. Independently calculate the first-iteration error ratio.
ρ₁ = ε(1) / ε(0)  
Output: Input-error contraction factor, residual contraction factor, first-step error ratio and R².  

<details>
<summary>Original PDF page 22</summary>

![Page 22 — Convergence Rate Estimation Procedure](global-slides/page-22.png)

</details>

<a id="p23"></a>

### 23 · Error Contraction Ratio

- Each point represents one warm-start solve. 
- The x-axis shows the fitted input-error contraction factor over the selected tail, while the y-axis shows the first-step error ratio, ε(1)/ε(0). Smaller values indicate stronger error reduction.
- Below the equality line: stronger reduction in the first iteration.
- Above the equality line: stronger reduction per iteration in the fitted tail.
- On the equality line: equal reduction factors.

<details>
<summary>Original PDF page 23</summary>

![Page 23 — Error Contraction Ratio](global-slides/page-23.png)

</details>

<a id="p24"></a>

### 24 · Convergence Rate Results

|Metric|Samples|P05|Median|P95|
|---|---|---|---|---|
|Input-error contraction factor|666|0.0096|0.0429|0.6727|
|Residual contraction factor|666|0.0072|0.0375|0.6373|
|First-iteration error ratio|697|0.0036|0.0780|0.2881|
|Input-error fit R²|666|0.9405|0.9949|0.9999|
|Residual fit R²|666|0.9380|0.9881|0.9997|

<details>
<summary>Original PDF page 24</summary>

![Page 24 — Convergence Rate Results](global-slides/page-24.png)

</details>

---

## Predicting iteration counts (H-T)

<a id="p25"></a>

### 25 · Does Solver Effort Depend on the Current Situation?

Rate fits describe convergence within a solve. Can information available at launch predict the effort required and improve iteration choices?

- **H-T** Can scene, vehicle state and solver history predict the iterations needed for reference-input accuracy?
- **H-F** Can situation information improve iteration choices when balancing accuracy against computation?

|Predictor set|Information|
|---|---|
|Constant (H-T training median)|No situation predictors|
|DS0|Scene|
|DS1|DS0 plus current vehicle state at launch|
|DS2|DS1 plus previous usable solve and solver history|

<details>
<summary>Original PDF page 25</summary>

![Page 25 — Does Solver Effort Depend on the Current Situation?](global-slides/page-25.png)

</details>

<a id="p26"></a>

### 26 · Ridge Regression Model

Predict effort or quality using standardized training features. Drop columns with zero variance.

- zᵢⱼ = (xᵢⱼ − μⱼ) / sⱼ, where xᵢⱼ is feature j for observation i and μⱼ is its training mean.
- Sample standard deviation sⱼ = √[Σᵢ(xᵢⱼ − μⱼ)² / (n − 1)].
- Z is the n × d standardized training matrix. Prediction ŷᵢ = ȳ + zᵢᵀβ.
- Minimize ‖y − ȳ1 − Zβ‖₂² / n + λ‖β‖₂².
- Estimated coefficients β̂ = (ZᵀZ + nλI)⁻¹ Zᵀ(y − ȳ1).

<details>
<summary>Original PDF page 26</summary>

![Page 26 — Ridge Regression Model](global-slides/page-26.png)

</details>

<a id="p27"></a>

### 27 · H-T Analysis: Predicting Required SQP Iterations

~~~text
FOR each start ∈ {warm, cold}, target ∈ {ℓ, ℓ⁺},
•     and subset ∈ {full, hard}: ( hard = ℓ⁺ ≥ 2)
  1. SELECT exact labels with complete, verified predictors.
     Use identical records for every model comparison.
  2. SPLIT by instance → training set and calibration set.
  3. FIT models on training data:
       Constant = median(ℓ)
       DS0, DS1, DS2 = ridge regression
       Select regularization using 5-fold instance-based CV.
  4. PREDICT calibration counts without rounding.
       MAE = Σ |predicted ℓ − recorded ℓ| / n
  5. COMPARE Constant → DS0 → DS1 → DS2.
       ΔMAE = previous MAE − next MAE
       Estimate 95% intervals by trajectory bootstrap.
  6. FLAG a practical improvement when:
       ΔMAE ≥ max(0.25, 0.10 × previous MAE)
       AND the interval’s lower endpoint > 0.
ℓ: required count, allowing iteration 0. ℓ⁺: positive-iteration counterpart.
Hard subset: ℓ⁺ ≥ 2. Positive ΔMAE: better prediction
~~~

<details>
<summary>Original PDF page 27</summary>

![Page 27 — H-T Analysis: Predicting Required SQP Iterations](global-slides/page-27.png)

</details>

<a id="p28"></a>

### 28 · State and history information improve cold-start prediction

Mean absolute prediction error (MAE), in SQP iterations.

|Model|Warm MAE|Cold MAE|
|---|---|---|
|Constant|0.370|1.142|
|Scene|0.468|1.208|
|Scene + state|0.466|1.062|
|Scene + state + history|0.403|0.773|

DS2 reduced cold-start MAE by about 32.3% relative to the constant baseline. Adding history reduced MAE by 0.289 iterations (95% bootstrap interval 0.137–0.441), meeting the practical criterion. The constant baseline performed best for warm starts.

<details>
<summary>Original PDF page 28</summary>

![Page 28 — State and history information improve cold-start prediction](global-slides/page-28.png)

</details>

<a id="p29"></a>

### 29 · Predicting the required number of iterations

|Start|Added information|MAE reduction|95% bootstrap interval|Practical improvement|
|---|---|---|---|---|
|Warm|Scene, constant → DS0|−0.098|[−0.185, −0.010]|No|
|Warm|State, DS0 → DS1|0.002|[−0.053, 0.050]|No|
|Warm|History, DS1 → DS2|0.063|[0.022, 0.109]|No|
|Cold|Scene, constant → DS0|−0.067|[−0.572, 0.432]|No|
|Cold|State, DS0 → DS1|0.147|[0.085, 0.204]|No|
|Cold|History, DS1 → DS2|0.289|[0.137, 0.441]|Yes|

For these comparisons, require a reduction of at least 0.25 iterations and an interval entirely above zero. Only cold-start history met both criteria. Positive values indicate lower prediction error.

<details>
<summary>Original PDF page 29</summary>

![Page 29 — Predicting the required number of iterations](global-slides/page-29.png)

</details>

<a id="p30"></a>

### 30 · H-T: Improvement and Robustness

- From the plot we can say that there is visible improvement for the cold start with the information provided but there is very small improvement for the warm start

<details>
<summary>Original PDF page 30</summary>

![Page 30 — H-T: Improvement and Robustness](global-slides/page-30.png)

</details>

<a id="p31"></a>

### 31 · H-T: Improvement and Robustness

The figure compares the change in mean absolute prediction error when adding scene, launch state and history. Separate panels show warm and cold starts. See page 29 for the numerical intervals.

<details>
<summary>Original PDF page 31</summary>

![Page 31 — H-T: Improvement and Robustness](global-slides/page-31.png)

</details>

---

## Choosing an iteration count (H-F)

<a id="p32"></a>

### 32 · Can vehicle and scene information help us choose how many solver iterations to execute?

**Using vehicle-state information to choose solver effort** · Family 1 warm starts at a cost of 0.01 per iteration.

Decision cost = input error + cost per iteration × iterations executed.

|Term|Meaning|
|---|---|
|Iteration budget|Chosen number of iterations|
|Budget mismatch rate|Percentage of choices different from the best measured choice|
|Mean regret|Average extra measured cost of the selected count|
|Effort price|Cost assigned to each iteration|

|Information|Different choice|Average extra cost|
|---|---|---|
|None|42.9%|0.02609|
|Scene|36.4%|0.01007|
|Scene + launch state|12.6%|0.00264|

<details>
<summary>Original PDF page 32</summary>

![Page 32 — Can vehicle and scene information help us choose how many solver iterations to execute?](global-slides/page-32.png)

</details>

<a id="p33"></a>

### 33 · H-F: Selecting an Iteration Budget

Warm starts at a cost of 0.01 per iteration.

|Model|Mismatch|Mean regret|
|---|---|---|
|Constant|42.9%|0.02609|
|DS0|36.4%|0.01007|
|DS1|12.6%|0.00264|

Adding state to scene reduced mismatch by 23.9 percentage points [14.6, 33.9] and mean extra cost by 0.00743 [0.00375, 0.01172]. Both intervals are positive. The improvement depends on price and initialization.

<details>
<summary>Original PDF page 33</summary>

![Page 33 — H-F: Selecting an Iteration Budget](global-slides/page-33.png)

</details>

<a id="p34"></a>

### 34 · H-F: Budget-Selection Performance

The two charts compare average extra decision cost and the percentage of choices differing from the measured optimum across iteration prices. They show constant, scene and scene-plus-state predictions for 247 warm and 232 cold calibration cases.

<details>
<summary>Original PDF page 34</summary>

![Page 34 — H-F: Budget-Selection Performance](global-slides/page-34.png)

</details>

---

## State perturbations

<a id="p35"></a>

### 35 · State Sensitivity at a Fixed Scene

Provisional cold-start evidence. Of 125 perturbations, 77 produced exact labels, nine produced lower bounds and 39 remained unresolved  

<details>
<summary>Original PDF page 35</summary>

![Page 35 — State Sensitivity at a Fixed Scene](global-slides/page-35.png)

</details>

<a id="p36"></a>

### 36 · Solver effort exhibits state dependence

|Problem|Minimum iterations|Maximum iterations|
|---|---|---|
|1|5|57|
|2|3|5|
|3|3|6|
|4|1|23|
|5|4|52|

With each scene fixed, changing lateral offset and speed error together changed the required iteration count. A single allowance may be insufficient for some situations and unnecessarily large for others.

<details>
<summary>Original PDF page 36</summary>

![Page 36 — Solver effort exhibits state dependence](global-slides/page-36.png)

</details>

<a id="p37"></a>

### 37 · State Sensitivity at a Fixed Scene

|Problem|Known range, all points|Known range, same passing sides as centre|Unresolved|
|---|---|---|---|
|1|5–57|5–57|6/25 (24%)|
|2|3–5|3–5|10/25 (40%)|
|3|3–6|3–6|10/25 (40%)|
|4|1–23|1–23|5/25 (20%)|
|5|4–52|4–52|8/25 (32%)|

Of 125 results, 77 counts were known, 9 were lower bounds and 39 remained unresolved. The scene and longitudinal speed stayed fixed within each problem. Problems 1, 4 and 5 showed large changes even with the same passing sides.

<details>
<summary>Original PDF page 37</summary>

![Page 37 — State Sensitivity at a Fixed Scene](global-slides/page-37.png)

</details>

<a id="p38"></a>

### 38 · Sensitivity of Required Iterations to State Perturbations

Mean absolute change in required iterations between neighboring points with known counts, holding the other variable fixed.

|Problem|0.25 m lateral step|1 m/s speed-error step|
|---|---|---|
|1|8.63|2.69|
|2|0.44|0.44|
|3|0.94|0.44|
|4|6.47|6.03|
|5|3.24|5.76|
|Pooled mean|3.42|3.15|

Lateral changes were larger for problems 1, 3 and 4. Speed-error changes were larger for problem 5. The small pooled difference does not establish general dominance.

<details>
<summary>Original PDF page 38</summary>

![Page 38 — Sensitivity of Required Iterations to State Perturbations](global-slides/page-38.png)

</details>

---

## SCALEXIO timing (S6)

<a id="p39"></a>

### 39 · Experimental Framework for Real-Time Solver Evaluation

How do background memory traffic, problem identity at a fixed iteration count and prolonged execution affect controller timing?

|Parameter|Gate A|Gate B′|
|---|---|---|
|Hardware|SCALEXIO HCP P04-004|SCALEXIO HCP P04-004|
|Problems|10|10|
|SQP iterations|5|10|
|Memory load|Variable|Disabled|
|Period|50 ms|Experimentally determined|
|Sequence|Scheduled replay|Cyclic replay|
|Investigation|Memory interference|Sustained performance|

<details>
<summary>Original PDF page 39</summary>

![Page 39 — Experimental Framework for Real-Time Solver Evaluation](global-slides/page-39.png)

</details>

<a id="p40"></a>

### 40 · Calibration of Background Memory Workload

Generate repeatable memory traffic. Every millisecond the background task writes K cache lines within a 64 MiB buffer. Adjust K to achieve the target turnaround.

|Load (%)|Cache lines K|Target (µs)|Measured (µs)|
|---|---|---|---|
|0|0|0|0.82|
|1|2,500|10|9.72|
|2|5,100|20|18.58|
|5|13,100|50|46.09|
|10|26,400|100|92.55|
|25|66,400|250|230.73|
|50|133,000|500|464.93|
|75|200,000|750|699.27|
|100|260,000|900|907.73|

<details>
<summary>Original PDF page 40</summary>

![Page 40 — Calibration of Background Memory Workload](global-slides/page-40.png)

</details>

<a id="p41"></a>

### 41 · Memory load calibration

Conclusion  
- Background task turnaround increased consistently with the number of cache lines written.
- All nonzero workload levels were calibrated within 8% of their prescribed targets.
Maximum nominal load corresponds to a target execution time of 900 µs within the 1 ms task period.  

<details>
<summary>Original PDF page 41</summary>

![Page 41 — Memory load calibration](global-slides/page-41.png)

</details>

<a id="p42"></a>

### 42 · Influence of Memory Traffic on Controller Execution

Does memory traffic affect NMPC timing? Repeat each of ten problems 20 times at each load, using five SQP iterations per execution.

|Metric|w = 0|w = 100|
|---|---|---|
|Executions|200|200|
|Minimum problem median (ms)|38.905|39.093|
|Maximum problem median (ms)|53.434|53.678|
|Problems exceeding 50 ms|4|4|
|Overruns|80|80|
|Overrun rate|40%|40%|

For problem i, ΔTᵢ = median(Tᵢ at w = 100) − median(Tᵢ at w = 0).

<details>
<summary>Original PDF page 42</summary>

![Page 42 — Influence of Memory Traffic on Controller Execution](global-slides/page-42.png)

</details>

<a id="p43"></a>

### 43 · Controller turnaround at w=0 and w=100

Conclusion  
- All ten optimization problems exhibited an increase in median turnaround, ranging from 178 to 268 µs.
- The additional workload did not increase the observed number of overruns.
- Execution-time variation across optimization problems was substantially greater than the observed memory-load effect.

<details>
<summary>Original PDF page 43</summary>

![Page 43 — Controller turnaround at w=0 and w=100](global-slides/page-43.png)

</details>

<a id="p44"></a>

### 44 · Determination of the Solver Execution Period

Can ten SQP iterations finish within 50 ms?

|Metric|50 ms|100 ms|121 ms|
|---|---|---|---|
|Solver executions|1,200|600|496|
|SQP iterations per solve|10|10|10|
|Median turnaround (ms)|94.833|94.856|92.099|
|P99 turnaround (ms)|109.828|110.027|110.034|
|Maximum turnaround (ms)|109.936|110.280|110.326|
|Deadline misses|1,200|180|0|
|Miss rate|100%|30%|0%|
|Overrun counter increase|1,560|180|0|

<details>
<summary>Original PDF page 44</summary>

![Page 44 — Determination of the Solver Execution Period](global-slides/page-44.png)

</details>

<a id="p45"></a>

### 45 · Determination of the Solver Execution Period

Can ten iterations finish within the original 50 ms period? S6 adds 10% to the 99th percentile of measured task turnaround.

**Replay period = 1.1 × 109.828 ms = 120.811 ms, rounded upward to 121 ms.**

Problem medians varied from 78.72 to 109.54 ms at identical iteration counts. All 496 validation executions completed without overruns at 121 ms. The NMPC prediction grid stayed unchanged.

<details>
<summary>Original PDF page 45</summary>

![Page 45 — Determination of the Solver Execution Period](global-slides/page-45.png)

</details>

<a id="p46"></a>

### 46 · Sustained Computational Performance

Does prolonged execution reduce performance? Three independent experiments used ten iterations per execution at a 121 ms task period.

- Throughput Q = Σᵢ Nᵢ / Σᵢ Tᵢ in iterations per second of task time, with Tᵢ in seconds.
- Latency tᵢ = Tᵢ / Nᵢ in milliseconds per iteration, with Tᵢ in milliseconds.

Nᵢ is the executed SQP count and Tᵢ is the measured task turnaround.

<details>
<summary>Original PDF page 46</summary>

![Page 46 — Sustained Computational Performance](global-slides/page-46.png)

</details>

<a id="p47"></a>

### 47 · Sustained Computational Performance

Observations  
- Computational throughput remained approximately 105.5 iterations/s throughout the experiments.
- The 99th-percentile latency remained approximately 11 ms per iteration.
- All three experiments completed without overruns.

<details>
<summary>Original PDF page 47</summary>

![Page 47 — Sustained Computational Performance](global-slides/page-47.png)

</details>

<a id="p48"></a>

### 48 · Early vs. Late Computational Performance

|Metric|Run 1|Run 2|Run 3|
|---|---|---|---|
|Executions|12,397|12,397|12,397|
|Overruns|0|0|0|
|Early throughput (iterations/s)|105.496|105.487|105.497|
|Late throughput (iterations/s)|105.459|105.476|105.482|
|Late / early ratio|0.99965|0.99990|0.99986|
|Early P99 (ms/iteration)|11.004|11.009|11.001|
|Late P99 (ms/iteration)|11.003|11.005|11.007|
|Absolute P99 change|0.013%|0.031%|0.052%|

<details>
<summary>Original PDF page 48</summary>

![Page 48 — Early vs. Late Computational Performance](global-slides/page-48.png)

</details>

<a id="p49"></a>

### 49 · Early vs. Late Computational Performance

Conclusions  
- All 37,191 solver executions, comprising 371,910 SQP iterations, completed without overruns.
- Throughput decreased by less than 0.04% across all three experiments.
- The absolute change in P99 latency remained below 0.06%, substantially below the S6 
comparison threshold of 5%.  
- Sustained solver execution demonstrated stable computational performance over the investigated 25-minute intervals.

<details>
<summary>Original PDF page 49</summary>

![Page 49 — Early vs. Late Computational Performance](global-slides/page-49.png)

</details>

---

## Appendix and model definitions

<a id="p50"></a>

### 50 · Choosing the penalty

- Candidate penalties λ ∈ {10⁻⁴, 10⁻³, 10⁻², 10⁻¹, 1, 10, 100, 1000}.
- Assign five folds by instance using fold(i) = mod(instanceᵢ − 1, 5).
- Pooled cross-validation mean squared error = Σᵢ (yᵢ − ŷᵢ)² / n. Each prediction excludes that instance’s fold at the candidate penalty.

<details>
<summary>Original PDF page 50</summary>

![Page 50 — Choosing the penalty](global-slides/page-50.png)

</details>

<a id="p51"></a>

### 51 · H-F: quality prediction and budget choice

- Candidate counts c ∈ {1, 2, 4, 8, 16, 32, 60}.
- Fit a separate model per count. yᵢ,c = log₁₀(max(qᵢ(c), 10⁻⁶)). Predicted error q̂ᵢ(c) = 10^ŷᵢ,c.
- Choose ĉᵢ = argmin over c of [q̂ᵢ(c) + pc].
- Evaluate Jᵢ(c,p) = qᵢ(c) + p × charged iterations at c.
- Mismatch measures how often the choice differs from the measured optimum. Regret measures the extra measured cost.
- Compare the constant training mean in log space, DS0 and DS1.

<details>
<summary>Original PDF page 51</summary>

![Page 51 — H-F: quality prediction and budget choice](global-slides/page-51.png)

</details>

<a id="p52"></a>

### 52 · H-F ANALYSIS

Training instances 1–20 and calibration instances 151–160 include warm and cold acquisitions. Each of 822 frozen problems was evaluated with both starts. Calibration used 127 warm and 106 cold rows.

|Predictor as printed in appendix|Warm MAE|Cold MAE|
|---|---|---|
|Constant|0.370|1.142|
|DS0 scene|0.485|1.208|
|DS1 scene + state|0.465|1.062|
|DS2 scene + state + history|0.412|0.774|

H-T requires all DS2 predictors to be finite. MAE measures deviation from the first iteration that reached the accuracy threshold.

- DS0 includes friction, road geometry, reference speed, time, lead and target positions and speeds, and lead acceleration.
- DS1 adds lateral and heading errors, speed error, lateral velocity, yaw rate, station, speed and obstacle distances.
- DS2 adds previous usable iterations, iteration-limit indicator, residual, activity counts and changes, and prediction error.

<details>
<summary>Original PDF page 52</summary>

![Page 52 — H-F ANALYSIS](global-slides/page-52.png)

</details>

<a id="p53"></a>

### 53 · H-F: choosing an iteration budget

At price 0.01, the calibration set contains 247 warm and 232 cold rows. Improvements vary with price.

|Start|Model|Decision mismatch|Mean regret|
|---|---|---|---|
|Warm|Constant|42.9%|0.02609|
|Warm|DS1|12.6%|0.00264|
|Cold|Constant|37.1%|0.01483|
|Cold|DS1|22.4%|0.01307|

<details>
<summary>Original PDF page 53</summary>

![Page 53 — H-F: choosing an iteration budget](global-slides/page-53.png)

</details>

<a id="p54"></a>

### 54 · Ht analysis

Can vehicle state improve predictions of the first iteration meeting the accuracy target? ℓ_needed = min {j such that εⱼ ≤ 0.01}. A sample needing two iterations and another needing twelve illustrate the variation H-T seeks to predict.

|Model|Available information|Question on identical calibration samples|
|---|---|---|
|Constant|Training median count|How well does a fixed prediction work?|
|DS0|Road, friction, traffic and time|How much does the scene explain?|
|DS1|DS0 plus launch state and obstacle distances|Does vehicle state help?|
|DS2|DS1 plus previous solver history|Does history add predictive information?|

<details>
<summary>Original PDF page 54</summary>

![Page 54 — Ht analysis](global-slides/page-54.png)

</details>

[Back to study index](#study-index)
