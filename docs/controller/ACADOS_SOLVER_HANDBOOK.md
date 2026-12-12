# Understanding acados: solver mathematics, settings and diagnostic interpretation

**A learning and debugging handbook for the ECU real-time control research project**

Prepared: 9 December 2026. Format: maintained Markdown source for a later illustrated, printable PDF.

> **Purpose**
> Understand what enters the solver, what it computes internally, how its settings affect the computation, and what its outputs actually establish. The five-state controller is the worked example. Vehicle simulation and deployment are outside the teaching focus.

> **Evidence boundary**
> Project settings below were inspected in source. The project requests acados v0.5.4, commit `d9d0ba2e8f127855119d38874af8a9570df1d8e5`. Installed MATLAB option declarations were read without executing MATLAB. This does not certify every existing compiled cache or historical recording. No solver, build, simulation, or result-production workflow was run to write this guide.

## Reading map

1. [The complete solver map](#1-the-complete-solver-map)
2. [Notation and dimensions](#2-notation-and-dimensions)
3. [The input contract](#3-the-input-contract)
4. [The controller dynamics](#4-the-controller-dynamics)
5. [From differential equations to shooting constraints](#5-from-differential-equations-to-shooting-constraints)
6. [Objective, weights and feedforward](#6-objective-weights-and-feedforward)
7. [Constraints and physical violation](#7-constraints-and-physical-violation)
8. [Soft slacks and penalty mathematics](#8-soft-slacks-and-penalty-mathematics)
9. [Multipliers and the KKT conditions](#9-multipliers-and-the-kkt-conditions)
10. [One complete SQP iteration](#10-one-complete-sqp-iteration)
11. [Gauss-Newton and exact Hessians](#11-gauss-newton-and-exact-hessians)
12. [Regularization methods](#12-regularization-methods)
13. [Globalization and step acceptance](#13-globalization-and-step-acceptance)
14. [HPIPM and the inner QP](#14-hpipm-and-the-inner-qp)
15. [Condensing and Riccati algorithms](#15-condensing-and-riccati-algorithms)
16. [Scaling and numerical conditioning](#16-scaling-and-numerical-conditioning)
17. [Warm and cold initialization](#17-warm-and-cold-initialization)
18. [Residuals, status and stopping](#18-residuals-status-and-stopping)
19. [Time and computational effort](#19-time-and-computational-effort)
20. [Project solver-profile comparison](#20-project-solver-profile-comparison)
21. [Understanding the S3b studies](#21-understanding-the-s3b-studies)
22. [How to analyze histories and make graphs](#22-how-to-analyze-histories-and-make-graphs)
23. [Worked recording interpretations](#23-worked-recording-interpretations)
24. [Debugging trees](#24-debugging-trees)
25. [Source and signal map](#25-source-and-signal-map)
26. [Self-check questions](#26-self-check-questions)
27. [Glossary and references](#27-glossary-and-references)

Read Chapters 1-10 first; then 11-20 for numerical settings; use 21-27 while interpreting results.

## 1. The complete solver map

```mermaid
flowchart TD
    A[Fixed problem data: x0, P, bounds, references] --> C[Current primal and dual iterate]
    B[Initial guesses: X, U, sl, su, pi, lambda] --> C
    C --> D[Evaluate objective, constraints and derivatives]
    D --> E[Construct local QP and Hessian]
    E --> F[Regularization]
    F --> G[Partial condensing]
    G --> H[HPIPM: inner QP iterations]
    H --> I[Expand solution and recover search direction]
    I --> J[Globalization: choose step length]
    J --> K[Update primal and dual variables]
    K --> L{Termination conditions met?}
    L -->|No, effort available| D
    L -->|Yes, or limit/failure| M[Return candidate, status, residuals, timing]
```

**acados** assembles numerical algorithms for optimal control. **CasADi** constructs symbolic expressions and derivatives used by generated functions. **HPIPM** solves the quadratic subproblems. **BLASFEO** supplies specialized linear algebra. These are different layers, not interchangeable names for the nonlinear solver. [R1, R3, R4]

> **Important**
> A returned array is a candidate result. Its existence alone does not prove convergence, feasibility, physical safety, or suitability for command application.

## 2. Notation and dimensions

Use three separate iteration indices:

| Index | Meaning | Example |
|---|---|---|
| `k` | Prediction stage | 0 through 40 |
| `i` | Outer SQP iteration | 0 is the supplied initialization |
| `j` | Inner QP/interior-point iteration | Several can occur inside one SQP iteration |

The project state and control are

$$
\boxed{x_k=[e_k,\ \psi_k,\ \tilde v_k,\ v_{y,k},\ \gamma_k]^\mathsf T,
\qquad u_k=[F_{x,k},\ F_{y,k},\ M_{z,k}]^\mathsf T.} \tag{1}
$$

| Quantity | Meaning | Unit | Horizon shape |
|---|---|---|---|
| `e` | Lateral error relative to reference path | m | One per state node |
| `psi` | Controller heading-error coordinate | rad | One per state node |
| `v_tilde` | Along-path speed error | m/s | One per state node |
| `vy` | Vehicle lateral velocity | m/s | One per state node |
| `gamma` | Yaw rate | rad/s | One per state node |
| `Fx`, `Fy` | Longitudinal/lateral force | N | One per input stage |
| `Mz` | Yaw moment | N m | One per input stage |
| `X` | Predicted states | Mixed | 5 by 41 |
| `U` | Predicted controls | Mixed | 3 by 40 |
| `P` | Fixed stage parameters | Mixed | 19 by 41 |
| `sl`, `su` | Lower/upper soft-constraint slacks | Constraint-dependent | 5 by 40 each |
| `pi` | Dynamics equality multipliers | Constraint-dependent | 5 per shooting interval |
| `lam` | Inequality/bound multipliers | Constraint-dependent | Stage-dependent |

There are 205 state entries, 120 controls and 400 soft-slack entries: 725 primal entries before elimination of fixed quantities. Condensing and fixed initial-state treatment change the actual linear-system dimensions. Multipliers are additional dual quantities, not extra physical states.

Here `z` will denote the stacked optimization variables. This is mathematical shorthand; the acados field named `z` means algebraic states. This controller has no algebraic-state variables.

## 3. The input contract

```text
One frozen problem
├── Initial-state equality: x[0] = measured launch state
├── P[:, k]: fixed scene and model parameters
├── Lower/upper input bounds
├── Lower/upper nonlinear-constraint bounds
├── Cost references and weights
└── Numerical settings and initial guesses
```

**Parameters are fixed during a solve.** The solver optimizes `X`, `U` and soft slacks; it does not optimize the recorded obstacle centers, `vx`, station trajectory, or reference-speed parameters in `P`.

| MATLAB entry | Parameter | Meaning |
|---|---|---|
| 1 | `vx` | Longitudinal speed, frozen as parameter |
| 2 | `s` | Predicted longitudinal station |
| 3 | `psi_pvr` | Reference sideslip correction |
| 4 | `dpsi_pr` | Path-heading derivative with respect to station |
| 5 | `dpsi_pvr` | Sideslip-correction derivative |
| 6-7 | `ddpsi_pr`, `ddpsi_pvr` | Second station derivatives |
| 8-9 | `vr`, `dvr` | Reference speed and its station derivative |
| 10-13 | Obstacle 1 | Station, lateral offset, lateral/longitudinal semi-axes |
| 14-17 | Obstacle 2 | Same order |
| 18-19 | `emin`, `emax` | Lateral-error lower/upper bounds |

> **Indexing warning**
> MATLAB parameter 18 corresponds to a zero-based recorded element `[17]`. Prediction stage 0 is MATLAB column 1. Confusing these conventions can produce convincing but incorrect plots.

`x0` fixes the initial state. `x_init` guesses a trajectory. Changing a guess must not change the launch equality. Likewise, changing `P` changes the problem; changing `X_init` changes where the numerical search starts.

## 4. The controller dynamics

Define

$$
\theta=\psi+\psi_{pvr},\qquad q=\tilde v+v_r.
$$

The implemented right-hand side is

$$
\boxed{
\begin{aligned}
\dot e &= v_x\sin\theta+v_y\cos\theta,\\
\dot\psi &=\gamma-(\psi'_{pr}+\psi'_{pvr})q,\\
\dot{\tilde v} &=\frac{F_x}{m}\cos\theta-\frac{F_y}{m}\sin\theta
                 +\psi'_{pr}q\dot e-v'_r q,\\
\dot v_y &=\frac{F_y}{m}-v_x\gamma,\\
\dot\gamma &=\frac{M_z}{I_z}.
\end{aligned}} \tag{2}
$$

Primes here mean station derivatives, not time derivatives. `m` is mass and `Iz` is yaw inertia. These equations document `vehicle_rhs.m`; they are not a generic substitute model.

The dependencies explain coupling:

```text
Fx → speed-error dynamics → station-rate quantity q
Fy → lateral velocity AND speed-error dynamics
Mz → yaw rate → heading error AND lateral-velocity dynamics
heading + lateral velocity → lateral position
P: curvature/reference speed/obstacle station → dynamics, cost, constraints
```

For small `theta`, `e_dot` is approximately `vx*theta + vy`. A small heading error at high speed can therefore produce substantial lateral drift.

The recorded ASM speed-error adapter uses

$$
\tilde v=v_x\cos\theta-v_y\sin\theta-v_r. \tag{3}
$$

This measurement definition and the prediction dynamics serve different roles. Check that the same coordinate/reference conventions feed both. The five-state prediction model treats `vx` and station as parameters; it does not independently integrate them as extra states.

## 5. From differential equations to shooting constraints

The project uses `Ts = 0.05 s`, `N = 40`: a 2 s prediction horizon. ERK with four stages and one integration step gives the configured RK4 map:

$$
\begin{aligned}
a_1&=f(x_k,u_k,p_k),\\
a_2&=f(x_k+\tfrac{T_s}{2}a_1,u_k,p_k),\\
a_3&=f(x_k+\tfrac{T_s}{2}a_2,u_k,p_k),\\
a_4&=f(x_k+T_sa_3,u_k,p_k),\\
F(x_k,u_k,p_k)&=x_k+\tfrac{T_s}{6}(a_1+2a_2+2a_3+a_4).
\end{aligned} \tag{4}
$$

Multiple shooting introduces states at every node and enforces

$$
c_k(z)=F(x_k,u_k,p_k)-x_{k+1}=0. \tag{5}
$$

An initial trajectory need not satisfy these equations. Its defects are the mismatch between neighboring guessed states and integrated predictions.

> **Interpretation**
> More accurate integration improves the discretized model; more SQP iterations improve optimization of that model. Neither automatically fixes wrong parameters or coordinate signs. Parameters are supplied per shooting interval; they are not automatically re-interpolated from future measurements at internal RK stages.


### 5.1 How CasADi derivatives reach the local QP

Symbolic expressions describe f, the cost residual and h. Automatic differentiation applies the chain rule to their expression graph, generating derivatives evaluated numerically at each iterate. It is not finite differencing and does not require guessing a small perturbation step for every derivative evaluation.

For `y=sin(x^2)`, a graph has `a=x^2`, `y=sin(a)`. The chain rule gives `dy/dx=cos(a)*2x`. Forward differentiation propagates input-direction changes through the graph; reverse differentiation propagates output sensitivity backward. Both calculate derivatives of the represented arithmetic model, up to numerical evaluation accuracy, not of the unmodeled real plant.

For RK4, the derivative of F includes derivatives through all intermediate stages. Treating `dF/dx` as simply `I+Ts*df/dx` would instead be a first-order Euler approximation. Consistent integrator sensitivities matter to shooting Jacobians and exact-Hessian behavior.

The software layers are therefore: expressions and automatic differentiation → generated numerical functions → integrator/model evaluations → SQP assembly. A CasADi allocation/loading failure occurs before this numerical optimization, and should not be interpreted as a KKT convergence failure.

## 6. Objective, weights and feedforward

The stage residual is

$$
r_k=\begin{bmatrix}x_k\\u_k-u_{ff}(p_k)\end{bmatrix},
\qquad \ell_k=\tfrac12r_k^\mathsf TW r_k+\ell_{s,k}. \tag{6}
$$

The nonlinear least-squares interface uses zero `yref` because feedforward is already subtracted inside the residual expression. Zero `yref` does not mean zero desired physical force.

$$
\boxed{J=\sum_{k=0}^{N-1}\ell_k+\tfrac12x_N^\mathsf TW_e x_N.} \tag{7}
$$

The configured weights are

$$
W=\operatorname{diag}(20,50,2,0.1,0.1,10^{-6},10^{-6},10^{-7}),
\quad W_e=10\operatorname{diag}(20,50,2,0.1,0.1).
$$

Stage cost scaling is explicitly one: this implementation does not multiply the discrete sum by `Ts`.

**Example:** a 1 m lateral error contributes 10 objective units at one stage; a 1000 N lateral-force deviation contributes 0.5. Comparing weights without their units and typical variable magnitudes is misleading.

Let `beta = psi_pvr`, `kappa = psi'_pr`, `a = psi'_pr + psi'_pvr` and `a' = psi''_pr + psi''_pvr`. The implemented feedforward is

$$
\begin{aligned}
F_{x,ff}&=m(\cos\beta\,v'_rv_r+\sin\beta\,\kappa v_r^2),\\
F_{y,ff}&=m(\cos\beta\,\kappa v_r^2-\sin\beta\,v'_rv_r),\\
M_{z,ff}&=I_z(a'v_r^2+a v'_rv_r).
\end{aligned} \tag{8}
$$

Thus changing reference speed affects more than the speed-error state: it changes feedforward, trajectory construction and potentially obstacle encounter timing.

## 7. Constraints and physical violation

Hard input limits are

$$
[-9000,-9000,-6000]^\mathsf T\le u_k\le[4500,9000,6000]^\mathsf T.
$$

The nonlinear constraint vector has the fixed order

$$
h_k=[v_y,\ \gamma,\ e,\ h_{o1},\ h_{o2}]^\mathsf T,
\quad
h_o=\left(\frac{e-e_o}{a_o}\right)^2+
\left(\frac{s-s_o}{b_o}\right)^2-1. \tag{9}
$$

Obstacle interpretation: `h_o > 0` outside, `h_o = 0` on, `h_o < 0` inside the safety ellipse. This is not Euclidean distance in metres.

Stability magnitudes are

$$
\bar v_y=0.02\mu_f g v_x,\qquad
\bar\gamma=0.85\mu_f g/v_x. \tag{10}
$$

`mu_f` denotes friction here; later `mu_IP` will denote an interior-point barrier quantity. They are unrelated despite commonly sharing the letter mu.

Bounds are `[-vbar_y; -gammabar; emin; 0; 0]` and `[vbar_y; gammabar; emax; 1e15; 1e15]`. The large number is numerical infinity, not a physical upper obstacle limit. All five rows are softened at stages 0-39. There is no terminal nonlinear constraint in this model.

The source sets F1-F3 lateral limits to `[-1.75, 5.25] m`, F4 to `[-1.75, 1.75] m`. Generated geometry puts the ego-lane center at zero and second-lane center at `+3.75 m`. A lateral bound represents a road corridor only when those coordinates match the actual reference/road geometry. It is not an explicit vehicle-footprint collision constraint.

## 8. Soft slacks and penalty mathematics

For each bounded constraint:

$$
\boxed{l_h-s_l\le h(z)\le u_h+s_u,
\qquad s_l\ge0,\ s_u\ge0.} \tag{11}
$$

The project penalty is

$$
\boxed{\ell_s=z_l^\mathsf Ts_l+z_u^\mathsf Ts_u
+\tfrac12s_l^\mathsf TZ_ls_l+\tfrac12s_u^\mathsf TZ_us_u.} \tag{12}
$$

Here `zl = zu = 1e6*ones(5,1)` and `Zl = Zu = 1e6*ones(5,1)` specify diagonal quadratic weights through the acados interface. The symbol `z_l` is a cost coefficient, not an algebraic state.

| Slack row | Relaxed quantity | Unit |
|---|---|---|
| 1 | Lateral velocity | m/s |
| 2 | Yaw rate | rad/s |
| 3 | Lateral error | m |
| 4-5 | Obstacle ellipse function | Dimensionless |

**Worked lateral example:** if `emin = -1.75` and the predicted `e = -2.35 m`, feasibility of the softened lower inequality needs `sl >= 0.60 m`. At exactly 0.60:

$$
\ell_s=10^6(0.60)+\tfrac12 10^6(0.60)^2=780000.
$$

The physical exceedance is 0.60 m, but the softened inequality can be satisfied exactly. This explains a small inequality residual together with a large original-bound violation.

For the previously inspected recorded stage-zero slack `s = 0.6019313313 m`, the source coefficients give approximately 783092 objective units at that stage. The coefficient identity of that historical executable was not verified; this is a source-based calculation, not a reconstructed historical total cost.

> **Important: initial versus optimized slack**
> `slacks_init` starts the search. Returned `sl/su` are optimization outputs. The final objective uses the final primal slack variables, not merely their initial guesses.

The scalar slope is

$$
\frac{d\ell_s}{ds}=z+Zs,\qquad \frac{d^2\ell_s}{ds^2}=Z. \tag{13}
$$

The linear term gives nonzero marginal cost at zero. The quadratic term makes larger violations increasingly expensive. Finite penalties are a trade-off, not an unconditional guarantee of zero violation. Exact-penalty results require assumptions and sufficiently large weights relative to relevant multipliers; they are not a blanket certificate for an unconverged run.

### Equation-to-graph example

| Lateral slack `s` (m) | Penalty | Slope |
|---:|---:|---:|
| 0 | 0 | 1000000 |
| 0.1 | 105000 | 1100000 |
| 0.3 | 345000 | 1300000 |
| 0.6 | 780000 | 1600000 |
| 1.0 | 1500000 | 2000000 |

```mermaid
xychart-beta
    title "Illustrative lateral-slack penalty, coefficients 1e6"
    x-axis "Slack (m)" [0, 0.1, 0.3, 0.6, 1.0]
    y-axis "Objective units" 0 --> 1500000
    line [0, 105000, 345000, 780000, 1500000]
```

These are analytic teaching values, not new solver results. Renderers without Mermaid support can use the table.

## 9. Multipliers and the KKT conditions

Stack all primal variables into `z`, equalities into `c(z)=0` and inequalities into `g(z)<=0`. Define

$$
\mathcal L(z,\pi,\lambda)=J(z)+\pi^\mathsf Tc(z)+\lambda^\mathsf Tg(z). \tag{14}
$$

The first-order KKT conditions are

$$
\boxed{
\begin{aligned}
\nabla_z\mathcal L&=0 &&\text{stationarity},\\
c(z)&=0 &&\text{equality feasibility},\\
g(z)&\le0,\quad\lambda\ge0 &&\text{inequality/dual feasibility},\\
\lambda_jg_j(z)&=0 &&\text{complementarity}.
\end{aligned}} \tag{15}
$$

They are necessary for a suitably regular local optimum; they are not proof of a global optimum in this nonconvex problem.

### Dynamics multipliers pi

With the convention `c_k = F_k - x_{k+1}`, the interior-state stationarity equation contains

$$
\ell_{x,k}+F_{x,k}^\mathsf T\pi_k-\pi_{k-1}
+\text{bound/constraint terms}=0. \tag{16}
$$

This shows how a dynamics multiplier propagates information about future cost backward through the horizon. Reversing the equality convention reverses its multiplier sign. Never compare signs to a derivation until conventions match.

### Inequality multipliers lambda

For an upper bound `h(z)-u<=0`, the envelope interpretation is `dJ*/du = -lambda_u` locally, under sensitivity assumptions. Relaxing an expensive active bound can lower the optimum. Multiplier units are objective units divided by constraint units. Scaling the objective or constraint changes their numerical values.

### Why lambda near one million can be normal

For one lower soft bound, write `g = l-h-s<=0`, and let `nu>=0` be the multiplier of `-s<=0`. Slack stationarity gives

$$
z+Zs-\lambda-\nu=0. \tag{17}
$$

If `s>0`, then `nu=0` and `lambda=z+Zs`. At `s=0`, lambda and nu can split the balance. Therefore a nearly zero slack and a multiplier near `1e6` are not contradictory. Identify the actual bound row before interpreting any packed `lam` element.

### 9.1 Deriving a multiplier instead of guessing its meaning

Consider a scalar control-like quantity, with desired value 3 and upper bound b:

$$
\min_y \tfrac12(y-3)^2,\qquad y-b\le0.
$$

The Lagrangian is `L=0.5*(y-3)^2+lambda*(y-b)`. Stationarity gives `y-3+lambda=0`. If `b=1`, the unconstrained optimum 3 is unavailable, so `y*=1` and `lambda*=2`. The constraint is active and exactly satisfied: its violation is zero, while its multiplier is nonzero.

For `b<3`, the optimal value is `V(b)=0.5*(b-3)^2`, so `V'(b)=b-3=-lambda`. Increasing the upper bound from 1 to 1.01 changes the optimum cost from 2 to 1.98005, a reduction of 0.01995. The multiplier predicts approximately `-2*0.01=-0.02`. This is the local economic meaning of a multiplier, not a measure of violation.

If `b=4`, the unconstrained optimum `y=3` is feasible, the upper bound is inactive and `lambda=0`. If `b=3`, the constraint is tight but lambda can be zero: tightness alone does not imply strong sensitivity. This is the distinction behind weakly active constraints.

For this controller, a large lateral-bound multiplier suggests that small local changes in that constraint could significantly affect the modeled optimal objective, provided the iterate is near an appropriate regular solution. Far from convergence, a multiplier is still a numerical iterate, not a reliable measured sensitivity.

### 9.2 Dynamics costates as a backward value signal

Take scalar dynamics `x1=x0+u` and objective `J=0.5*r*u^2+0.5*q*x1^2`, with fixed x0. Use `c=x0+u-x1=0`:

$$
L=\tfrac12ru^2+\tfrac12qx_1^2+\pi(x_0+u-x_1).
$$

Stationarity yields `ru+pi=0` and `qx1-pi=0`. Therefore `pi=qx1` and

$$
u^*=-\frac{q}{r+q}x_0,\qquad x_1^*=\frac{r}{r+q}x_0.
$$

For `q=r=1` and `x0=2`, we obtain `u=-1`, `x1=1`, `pi=1`. The terminal state penalty sends a backward signal pi=1, balanced by control effort. With many stages and several coupled states, the same idea becomes a costate recursion. For the opposite dynamics-equality sign, pi reverses.

### 9.3 What one packed lambda value cannot tell you

Before interpreting a number, identify lower/upper side, bound type, stage, sign convention and scaling. A multiplier for the nonnegativity of a physical slack is not the same as a multiplier for its softened road inequality. The largest lambda in an array could belong to either or to an input/initial-state bound. Decode it first, then compare its complementarity product and associated margin.

## 10. One complete SQP iteration

At outer iterate `z_i`, compute objective gradient, dynamics Jacobians and constraint Jacobians:

$$
A_k=\frac{\partial F_k}{\partial x_k},\qquad
B_k=\frac{\partial F_k}{\partial u_k},\qquad
G=\frac{\partial g}{\partial z}.
$$

The local QP is schematically

$$
\boxed{
\begin{aligned}
\min_d\quad &\nabla J(z_i)^\mathsf Td+\tfrac12d^\mathsf TH_i d\\
\text{s.t.}\quad &c(z_i)+J_c(z_i)d=0,\\
&g(z_i)+J_g(z_i)d\le0.
\end{aligned}} \tag{18}
$$

QP variables are a local representation of the next candidate/direction, depending on formulation. The NLP update is conceptually `z_(i+1)=z_i+alpha_i*d_i`. Dual updates also depend on globalization settings; do not assume the same interpolation policy without checking options.

**One SQP iteration is not one evaluation and not one QP iteration.** It can contain derivative evaluation, regularization, condensing, many interior-point iterations, expansion and several line-search evaluations.

### 10.1 Why linearizing an obstacle can make a seemingly simple problem hard

For the ellipse constraint, the gradient with respect to lateral error is

$$
\frac{\partial h_o}{\partial e}=\frac{2(e-e_o)}{a_o^2}.
$$

At `e=e_o`, this derivative is zero. If longitudinal station is a fixed parameter in that stage, a first-order QP approximation has no lateral sensitivity at this exact centerline point, even though moving sideways helps in the nonlinear geometry. Slack can make the local QP feasible, but a large slack penalty does not invent the missing first-order gradient.

For example, at `s=s_o`, `e=e_o=0`, `a=3.2`, the exact function is `h(e)=e^2/10.24-1`, but its first-order approximation at zero is simply `h_lin=-1`. No lateral step improves that linearized value. At `e=0.2`, the derivative is 0.0390625 and the local model starts to favor increasing e. This illustrates how initialization can bias the side chosen and how a centered guess can be troublesome. It is not a diagnosis that this exact condition caused the recorded maneuver.

### 10.2 A Newton system is not a global model

The QP captures local derivatives, not every future consequence of a large move. Even a perfectly solved QP can suggest an NLP step that violates the true nonlinear constraints. Thus QP success, NLP progress and final physical interpretation are three separate questions. Globalization evaluates whether a proposed direction remains useful for the original nonlinear problem.

## 11. Gauss-Newton and exact Hessians

For `J(z)=0.5*r(z)'*W*r(z)`:

$$
\nabla^2J=J_r^\mathsf TWJ_r+
\sum_a (Wr)_a\nabla^2r_a. \tag{19}
$$

Gauss-Newton keeps the first term, which is positive semidefinite for positive-semidefinite W. The exact Lagrangian Hessian also includes multiplier-weighted second derivatives of dynamics and constraints.

$$
H_{exact}=\nabla^2J+\sum_k\pi_k\nabla^2c_k+
\sum_j\lambda_j\nabla^2g_j. \tag{20}
$$

**Controller-specific insight:** at a fixed stage parameter vector, `[x;u-u_ff(p)]` is affine in the decision variables. Its tracking-cost Hessian is already represented exactly by Gauss-Newton. The major difference in the reference profile is therefore the additional nonlinear dynamics/constraint curvature, not a mysterious new tracking-cost formula.

Exact curvature can improve local steps but can be indefinite and more expensive. Gauss-Newton can be cheaper and robust but may miss important constraint curvature. Neither guarantees the better solution for every sample.

### 11.1 Curvature is the rate at which the gradient changes

For a scalar function, the second derivative tells us whether the local slope grows or shrinks. In several variables, curvature along direction v is `v' H v`:

- Positive: the quadratic model bends upward along that direction.
- Zero: no quadratic curvature there; higher-order terms or constraints may still matter.
- Negative: the model bends downward; an unconstrained quadratic minimization may be unbounded along that direction.

An eigenvector is a special direction whose curvature is its eigenvalue times the squared vector length. The smallest eigenvalue identifies the most negative/least positive curvature, not the most violated constraint.

### 11.2 An exact-cost versus Gauss-Newton calculation

Take residual `r(y)=y^2-1` and cost `f(y)=0.5*(y^2-1)^2`. Then

$$
f'(y)=2y(y^2-1),\qquad f''(y)=6y^2-2,
\qquad H_{GN}=(r'(y))^2=4y^2.
$$

At `y=0`, the exact Hessian is -2 and Gauss-Newton gives 0. At `y=1`, both give 4 because the residual is zero. This shows why Gauss-Newton often improves near a small-residual least-squares solution: the omitted residual-weighted term becomes small. The example's nonlinear residual differs from this controller's affine tracking residual; dynamics and constraint curvature remain nonlinear here.

### 11.3 Why multipliers change an exact Hessian

With obstacle inequality `g=-h_o<=0`, its lateral second derivative is `-2/a_o^2`. In an exact Lagrangian Hessian the contribution is `-2*lambda_o/a_o^2`. Even though the tracking cost has positive curvature, an active obstacle multiplier can introduce negative curvature in this local direction. This is one concrete reason exact-Hessian reference QPs can need regularization. The physical safety ellipse and tracking weight did not change; the second-order local model did.

## 12. Regularization methods

Regularization modifies the local QP curvature, not directly the vehicle's physical cost coefficients. It helps create numerically suitable subproblems. In a nonconvex problem it can change the search path and final local solution.

For the explanatory eigendecomposition `H=Q*diag(d)*Q'`, MIRROR and PROJECT act spectrally:

$$
\boxed{d_j^{mirror}=\max(\epsilon,|d_j|),\qquad
d_j^{project}=\max(\epsilon,d_j).} \tag{21}
$$

These formulas describe the spectral operation; acados applies regularization within its structured OCP implementation. They are not a claim that it forms one giant dense eigendecomposition. [R2; installed option source]

| Original eigenvalue | MIRROR, epsilon=0.01 | PROJECT, epsilon=0.01 |
|---:|---:|---:|
| -4 | 4 | 0.01 |
| 0.001 | 0.01 | 0.01 |
| 10 | 10 | 10 |

### How that changes a direction

For a one-dimensional local QP with gradient `g=1`, the unconstrained direction is `d=-g/Hreg`. On the originally negative-curvature direction above:

| Method | Regularized curvature | Direction |
|---|---:|---:|
| MIRROR | 4 | -0.25 |
| PROJECT | 0.01 | -100 |

Constraints and globalization can sharply restrict these directions. This example explains why PROJECT is not automatically more conservative: clipping negative curvature to a small positive value can permit a large proposed step.

### Other methods and settings

| Method/setting | Meaning and interpretation |
|---|---|
| `NO_REGULARIZE` | No Hessian modification from this module; it does not disable all numerical safeguards inside HPIPM |
| `CONVEXIFY` | Structured optimal-control convexification, not elementwise clipping or simply `H + epsilon I` |
| `PROJECT_REDUC_HESS` | Reduced-space projection method; compatibility and positive-definiteness requirements must be checked before use |
| Levenberg-Marquardt | Adds positive damping, conceptually `H + eta I`; reduces large directions at the cost of changing local curvature |
| `reg_epsilon` | Floor used by the relevant regularization method; reference profiles explicitly use `1e-8` |

The current online source selects CONVEXIFY. Reference profiles select MIRROR or PROJECT. No-regularization is an isolated test profile. Newer acados documentation lists additional methods: availability must be checked against v0.5.4 before proposing a project option. This guide does not enable them.

> **Not the same thing**
> Physical slack penalties change the modeled trade-off. Hessian regularization changes the numerical local model. Merit-function penalties change step acceptance. All can be called a "penalty" informally, but they have different equations and roles.

### 12.1 NO_REGULARIZE: what is being left unchanged?

The instruction is to leave the Hessian unchanged by this NLP regularization module. It is not an instruction to bypass HPIPM's interior-point iterations, numerical floors, factorization logic or low-level primal regularization.

For `q(d)=0.5*d^2-d`, the unconstrained optimum is d=1; leaving this curvature alone is reasonable. For `q(d)=-2*d^2+d`, the unconstrained model tends to minus infinity as the magnitude of d grows. Box bounds such as `-1<=d<=1` make this example bounded, but it is still a nonconvex QP. A convex-QP algorithm is not thereby guaranteed to solve it globally.

There is a subtler case: the full Hessian may be indefinite, yet all equality-feasible directions may have positive curvature. That case motivates reduced-Hessian analysis. Whether a particular factorization can exploit it depends on the selected algorithm. Therefore a successful no-regularization run does not imply its full Hessian was positive definite, and a failed run does not prove the original OCP was infeasible.

**When interpreting Check 13:** compare matched problems and initializations, statuses, final residuals, first controls and work. Similar first controls alone do not prove identical trajectories, Hessians or convergence. A change of method can alter the local branch reached in a nonconvex problem.

### 12.2 Full versus reduced curvature: a numerical derivation

Consider the equality-constrained QP

$$
\min_d\ \tfrac12d^\mathsf THd+g^\mathsf Td,\qquad Ad=0.
$$

If columns of Z form a basis for the nullspace of A, every feasible direction is `d=Z*p`, and the feasible quadratic curvature is

$$
\boxed{H_{red}=Z^\mathsf THZ.}
$$

Take `H=diag(-4,2)` and `A=[1,0]`. The equality fixes d1=0. With `Z=[0;1]`, the reduced Hessian is 2: the negative first direction cannot be used. On the feasible line, `q= d2^2 + g2*d2`, a convex problem.

If the equality instead fixes d2=0, the available curvature is -4 and the reduced problem is genuinely nonconvex. Looking only at the full matrix's eigenvalues cannot distinguish those two cases. Conversely, full positive definiteness is a stronger, sufficient condition for positive curvature on every equality-feasible direction.

```text
Full variable space
├── Equality-infeasible directions → not available to the QP solution
└── Equality-feasible tangent directions Z
    └── Curvature that matters for equality-constrained minimization: Z' H Z
```

### 12.3 PROJECT_REDUC_HESS: preserve useful curvature in the feasible subspace

Conceptually, reduced-space regularization asks which directions remain after enforcing the linearized equalities, then repairs bad curvature relevant to those directions. It avoids treating every full-space negative direction as physically available. The nullspace formula above explains the principle; acados exploits OCP structure rather than requiring users to construct a dense Z.

Do not confuse this with projecting a trajectory into a feasible region. This method addresses second-order curvature, not direct satisfaction of nonlinear obstacle/road constraints.

The pinned interface describes this method as experimental and requires `qp_solver_ric_alg=0` and `qp_solver_cond_ric_alg=0`. The reason for the distinction is mathematical: the classical algorithms can work under reduced-Hessian positivity assumptions where a full-space square-root factorization may demand more. This is a compatibility requirement, not a recommendation to change this project. It is not one of the currently generated reference profiles.

### 12.4 CONVEXIFY: exploit the dynamics chain instead of clipping each eigenvalue

Write a local stage quadratic as

$$
q_k(x,u)=\tfrac12x^\mathsf TQ_kx+x^\mathsf TS_ku+
\tfrac12u^\mathsf TR_ku,
\qquad x_{k+1}=A_kx_k+B_ku_k
$$

for the homogeneous teaching case. There is freedom to move quadratic value terms between neighboring stages while preserving the objective on trajectories satisfying the dynamics.

Choose potentials `phi_k(x)=0.5*x' D_k*x` and form

$$
\widetilde q_k=q_k+\phi_k(x_k)-\phi_{k+1}(A_kx_k+B_ku_k),
\qquad \widetilde q_N=q_N+\phi_N(x_N).
$$

Summing along feasible dynamics cancels the intermediate potentials, leaving the original objective plus `phi_0(x0)`, a constant when x0 is fixed. For this sign convention the stage blocks change as

$$
\begin{aligned}
\widetilde Q_k&=Q_k+D_k-A_k^\mathsf TD_{k+1}A_k,\\
\widetilde S_k&=S_k-A_k^\mathsf TD_{k+1}B_k,\\
\widetilde R_k&=R_k-B_k^\mathsf TD_{k+1}B_k.
\end{aligned}
$$

This derivation explains structure-preserving cost transfers; it is not a line-for-line reproduction of Algorithm 6. For affine defects, the corresponding linear terms also need consistent treatment. Extra regularization may be needed when useful reduced curvature is insufficient, and dual recovery must account for the transformation.

**Scalar example:** fixed x0=0, dynamics x1=u, stage cost `u^2`, terminal cost `-0.5*x1^2`. In independent coordinates `[u,x1]`, the Hessian is `diag(2,-1)`, but along the dynamics the objective is `0.5*u^2`, positive. Choose `D1=1.5`. The transformed stage cost is `0.25*u^2` and terminal cost `0.25*x1^2`, both convex; their sum on x1=u is unchanged. We did not discard a useful feasible direction simply because the independent terminal coordinate had negative curvature.

The pinned CONVEXIFY code performs backward transfers, Schur-complement calculations and dual corrections. It also contains an explicit note that the algorithm considers dynamics equalities and that inequality handling is unfinished. Therefore we must not claim solution-preservation guarantees for arbitrary active-inequality cases in this controller. This caveat is relevant because road, stability and obstacle inequalities are present. It is a limitation to understand and test, not proof that CONVEXIFY caused a particular recorded failure. [R7; pinned `ocp_nlp_reg_convexify.c`]

### 12.5 Levenberg-Marquardt: damping the proposed movement

A common damping model is

$$
\min_d\ g^\mathsf Td+\tfrac12d^\mathsf THd+
\tfrac\eta2\|d\|^2,
\qquad (H+\eta I)d=-g.
$$

The extra term penalizes the step d, not necessarily the physical state z. For positive H, increasing eta shrinks directions. With `H=diag(0.001,10)` and `g=[1;1]`:

| eta | d1 | d2 |
|---:|---:|---:|
| 0 | -1000 | -0.1 |
| 0.1 | -9.9010 | -0.09901 |
| 1 | -0.9990 | -0.09091 |

This is especially useful when weak curvature proposes enormous directions. But with eigenvalue -4, eta=1 leaves -3: positive damping is not automatically enough to make an indefinite matrix positive definite. A global shift must exceed the magnitude of the most negative eigenvalue to make all eigenvalues positive in this simple model.

For nonlinear least squares, a scaled variant can use `H + eta*diag(H)` rather than `eta*I`. Different software options implement different variants; this equation teaches the damping mechanism, not an assertion that every acados option uses identical scaling. The inspected installed default for `levenberg_marquardt` is zero; adaptive damping is a separate option family, not something implicitly enabled by MIRROR.

### 12.6 reg_epsilon is a curvature floor, not an error tolerance

For MIRROR/PROJECT, epsilon limits how small a repaired eigenvalue can be. It is not a bound on road violation, a KKT acceptance tolerance, or the label's first-input error threshold. Its units depend on variable scaling and the Hessian coordinates.

For `H=diag(0,10)`, projection with epsilon=1e-8 produces condition number 1e9; epsilon=1e-2 produces condition number 1000. A larger floor can improve conditioning while modifying curvature more strongly. If a positive eigenvalue already exceeds epsilon, it is unchanged. Hence increasing epsilon has no effect until a relevant eigenvalue crosses the floor.

The project's reference value 1e-8 and residual tolerance 1e-10 serve entirely different purposes. There is no contradiction in a curvature floor being larger than a residual tolerance. In the pinned CONVEXIFY implementation, the epsilon option maps to an algorithm-specific delta; fallback branches include separate constants. Do not extrapolate the exact MIRROR/PROJECT eigenvalue-floor behavior to every branch of CONVEXIFY.

### 12.7 Which regularization question should I ask?

```text
Is the local Hessian numerically suitable for the selected QP factorization?
├── Already suitable → NO_REGULARIZE may suffice, subject to evidence
├── Full-space negative/weak eigenvalues → MIRROR/PROJECT or damping can repair them
└── Dynamics structure matters → reduced-space/CONVEXIFY theory may preserve more

Then separately ask:
Did the repaired QP give a useful direction for the nonlinear problem?
    → Inspect globalization, residual progress and actual resulting constraints.
```


### 12.8 Gershgorin damping: obtain a curvature bound without diagonalizing H

The pinned option list also includes `GERSHGORIN_LEVENBERG_MARQUARDT`. For a symmetric matrix H, every eigenvalue lies within the union of intervals centered at Hii with radius `ri=sum_(j!=i)|Hij|`. Consequently a lower bound on its smallest eigenvalue is

$$
\underline\lambda=\min_i\left(H_{ii}-\sum_{j\ne i}|H_{ij}|\right).
$$

Choose a shift `eta=max(0,epsilon-underline_lambda)`; the shifted bound for `H+eta*I` is at least epsilon. This avoids a full eigenvalue decomposition but can be conservative.

For `H=[[2,3],[3,2]]`, the bound is -1, exactly the smallest eigenvalue. With epsilon=0.1, eta=1.1 makes the eigenvalues 0.1 and 6.1. In other matrices the bound may be substantially below the actual smallest eigenvalue, so unnecessary damping can be introduced. This method gives a numerical curvature floor; it does not enforce the vehicle's road limits.

### 12.9 Visual comparison of what is modified

```mermaid
flowchart TD
    A[Local QP Hessian and equality structure] --> B{Treatment}
    B --> C[NO_REGULARIZE: leave this Hessian module unchanged]
    B --> D[MIRROR: reflect negative eigenvalues]
    B --> E[PROJECT: clip eigenvalues below a floor]
    B --> F[Reduced Hessian: examine feasible tangent curvature]
    B --> G[CONVEXIFY: backward structured cost transfers and repair]
    B --> H[LM: add damping to the step curvature]
    H --> I[Gershgorin variant: estimate needed shift from row bounds]
    C --> J[QP solve and nonlinear step acceptance still required]
    D --> J
    E --> J
    F --> J
    G --> J
    I --> J
```

## 13. Globalization and step acceptance

Local approximations are reliable near the current iterate, not necessarily far away. Globalization decides how to use a proposed direction. It means improving convergence behavior from a wider set of initial points, not finding a global optimum.

### Fixed step

The online source uses `FIXED_STEP` with `alpha=1`. It takes the configured full update without a merit-based backtracking acceptance test.

### Merit backtracking

A representative exact-penalty merit function is

$$
\phi_\rho(z)=J(z)+\rho\left(\|c(z)\|_1+
\|[g(z)]_+\|_1\right). \tag{22}
$$

This is a teaching form; acados' structured implementation and penalty updates should be read in the pinned source for exact details. A sufficient-decrease line search can test a condition of the form

$$
\phi_\rho(z+\alpha d)\le\phi_\rho(z)+\sigma\alpha D\phi_\rho(z;d). \tag{23}
$$

Backtracking reduces `alpha`, often geometrically, until an appropriate acceptance test passes or a step-length limit is reached. References explicitly use MERIT_BACKTRACKING. [R2]

### Worked overshoot example

Take `f(x)=x^4`, `x=1`, and an illustrative proposed direction `d=-3`:

| alpha | New x | f(new x) | Interpretation |
|---:|---:|---:|---|
| 1 | -2 | 16 | Worse than initial f=1 |
| 0.5 | -0.5 | 0.0625 | Large improvement |
| 0.25 | 0.25 | 0.00390625 | Smaller step can be better |

The direction is illustrative, not asserted to be Newton's direction for this function. A small accepted step is not inherently bad; repeated tiny steps with stagnant residuals warrant investigation.

### Funnel globalization

Funnel methods maintain a mechanism limiting acceptable infeasibility and decide between feasibility/objective progress. They are not equivalent to a constant merit weight. The project reference validation accepts a funnel option in addition to merit backtracking, but `create_solver` currently generates merit-backtracking profiles. Accepted-by-validation does not mean used-by-default.

### 13.1 Work through the merit trade-off numerically

Suppose an iterate has objective 100 and total scaled violation 0.1. A trial step reduces objective to 90 but increases violation to 0.3. With rho=10, merit changes from 101 to 93 and improves. With rho=100, it changes from 110 to 120 and worsens. Thus the merit penalty controls the priority of feasibility during step acceptance.

This does not mean rho is the same as `slack_linear`. The soft-slack cost is part of J and therefore part of the problem being solved. The merit penalty penalizes failure to satisfy that already-softened problem's equations/inequalities along intermediate iterates.

For a shortened trial at alpha=0.5, suppose objective=95 and violation=0.05. With rho=100, merit=100, better than the initial 110. This illustrates why the solver may reject a full step that improves the objective and accept a shorter one.

### 13.2 Armijo sufficient decrease and backtracking options

If directional derivative `Dphi=-20`, initial merit=100 and sigma=0.1, the sufficient-decrease bound for alpha=1 is 98. A trial merit of 99 decreases but does not decrease enough under that condition. At alpha=0.5 the bound is 99. Backtracking balances progress against trust in the local model.

| Option | Mechanism | Effect to look for |
|---|---|---|
| `globalization_alpha_reduction` | Multiplies alpha after a rejection | Smaller ratio shortens quickly; ratio near one tests more nearby candidates |
| `globalization_alpha_min` | Lower step threshold | Very small allowed steps may prolong stagnation; a larger threshold may terminate earlier |
| Sufficient-descent option | Enables a stricter acceptance condition | Prevents accepting negligible decrease in the situations it controls |
| `globalization_use_SOC` | Allows second-order correction | Can repair nonlinear feasibility error after an otherwise good linearized step |
| `globalization_full_step_dual` | Controls whether dual updates take a full step | Primal and dual changes need not share the same alpha |

The installed alpha-reduction default is 0.7. This produces the sequence 1, 0.7, 0.49, 0.343, and so on when repeatedly reduced. The method can accept the first satisfactory candidate; it does not generally minimize the merit exactly along the line. Other effective defaults can depend on generation and the chosen globalization.

### 13.3 Why a second-order correction can help

For equality `c(x,y)=x^2+y^2-1=0`, start at (1,0). A tangent step (0,t) satisfies the linearized equality, but the true point (1,t) has residual t^2. A correction in x of approximately `-t^2/2` cancels the leading-order error. For t=0.1, the tangent trial has residual 0.01; the corrected point (0.995,0.1) has residual 0.000025.

This example explains the Maratos-type issue: a direction can be good to first order yet fail nonlinear feasibility tests. SOC addresses this geometric error; it is not the same as tightening QP tolerances or increasing the soft-slack penalty.

### 13.4 Funnel logic: allow progress without pretending all iterates are feasible

Let `v(z)` measure infeasibility and `vmax_i` be an allowed envelope. A conceptual funnel keeps `v(z_trial)<=vmax_i` while distinguishing objective-focused steps from feasibility-focused steps. Successful feasibility progress can tighten the envelope for later iterates.

For example, with envelope 0.5 and current violation 0.4, an objective-improving trial with violation 0.45 may be admissible under an objective-step rule, while violation 0.8 lies outside the envelope. A different trial reducing violation to 0.1 may be accepted for feasibility even if objective temporarily rises. Exact switching and update conditions belong to the pinned implementation; this numerical illustration is not its complete acceptance algorithm.

The plot to understand a funnel is iteration versus violation with the envelope drawn above it. The plot to understand merit backtracking is alpha versus merit/violation. Both strategies seek useful NLP progress, not a globally optimal vehicle route.

## 14. HPIPM and the inner QP

HPIPM solves structured QPs inside SQP. It does not directly optimize the original nonlinear vehicle model in one step. [R3, R4]

Consider

$$
\min_d\ \tfrac12d^\mathsf THd+q^\mathsf Td,
\qquad Ad=b,\quad Cd\le r.
$$

Introduce the interior-point gap `t=r-Cd>0` and multipliers `lambda>0`. A perturbed primal-dual system is

$$
\begin{aligned}
Hd+q+A^\mathsf T\nu+C^\mathsf T\lambda&=0,\\
Ad-b&=0,\\
Cd+t-r&=0,\\
T\lambda-\mu_{IP}\mathbf1&=0.
\end{aligned} \tag{24}
$$

Here `T=diag(t)`. The product `t_j*lambda_j` approaches zero as the barrier parameter is reduced.

Newton's method solves a coupled linear system for corrections:

$$
\begin{bmatrix}
H&A^\mathsf T&C^\mathsf T&0\\
A&0&0&0\\
C&0&0&I\\
0&0&T&\Lambda
\end{bmatrix}
\begin{bmatrix}\Delta d\\\Delta\nu\\\Delta\lambda\\\Delta t\end{bmatrix}
=-\begin{bmatrix}r_d\\r_e\\r_i\\r_c\end{bmatrix}. \tag{25}
$$

Elimination/factorization exploits structure; the solver need not literally build this full dense matrix.

> **Two different slacks**
> `sl/su` allow physical constraint relaxation and are penalized in the objective. Interior-point `t` represents the positive gap of an inequality in the QP. An inequality that already includes a physical soft slack still has an interior-point gap. Do not interchange the arrays.

For `min 0.5*(d-2)^2` with `d<=1`, the optimum is `d=1`, gap `t=0`, multiplier `lambda=1`. On a central path, `t*lambda=mu_IP`; approaching the active bound reduces t while lambda approaches its nonzero limit.

### HPIPM modes and tolerances

| Setting | What changes | What to inspect |
|---|---|---|
| `hpipm_mode` | Bundled interior-point numerical policies | QP status, QP iterations, residuals and runtime |
| `BALANCE` | Installed MATLAB default, unless overridden | Actual generated options, not an assumed historical default |
| `ROBUST` | Robustness-oriented policy bundle | Whether failures reduce and additional work is acceptable |
| `SPEED`, `SPEED_ABS` | Speed-oriented policy bundles | Exact pinned implementation before attributing individual safeguards |
| `qp_solver_iter_max` | Maximum inner QP iterations | A QP limit is different from the SQP cap |
| QP residual tolerances | Accuracy required for the local subproblem | Over-solving early QPs versus inadequate late directions |

The project optionally generates separate ROBUST reference profiles with QP caps 100 or 200. A mode name is not a mathematical guarantee. For this pinned MATLAB interface the QP tolerance properties are initially empty; generation completes the settings. Read `ocp.json` or saved resolved options before claiming numeric QP tolerances.

A failed QP can originate from poor conditioning, bad derivative/data values, an unsuitable local approximation, iteration limits or factorization requirements. It does not automatically prove that the original nonlinear problem is infeasible.

### 14.1 The barrier central path, calculated explicitly

For the scalar QP `min 0.5*(d-2)^2`, `d<=1`, define `t=1-d>0`. A logarithmic barrier gives

$$
f_\mu(d)=\tfrac12(d-2)^2-\mu_{IP}\log(1-d).
$$

Differentiating gives `d-2+mu_IP/(1-d)=0`, so lambda=`mu_IP/t` and stationarity implies lambda=`2-d=1+t`. Therefore

$$
t(1+t)=\mu_{IP},\qquad
t=\frac{-1+\sqrt{1+4\mu_{IP}}}{2},\qquad d=1-t.
$$

| mu_IP | Interior gap t | d | lambda |
|---:|---:|---:|---:|
| 1 | 0.618034 | 0.381966 | 1.618034 |
| 0.1 | 0.091608 | 0.908392 | 1.091608 |
| 0.01 | 0.009902 | 0.990098 | 1.009902 |
| 0.0001 | 0.000100 approximately | 0.999900 approximately | 1.000100 approximately |

The barrier keeps the iterate strictly inside the inequality, then approaches its active boundary as mu_IP falls. This is why positive interior-point gaps are not evidence of physical bound relaxation.

### 14.2 Maintaining positivity and choosing primal/dual step lengths

If a component has t=0.1 and Newton proposes Delta_t=-0.2, a full step makes t negative. The maximum positivity-preserving alpha is 0.5. A fraction-to-boundary policy chooses less than that maximum, for example 0.495 with fraction 0.99. Multipliers require an analogous bound. Some policies use separate primal/dual steps; others couple them.

This is an inner-QP step-length decision. The outer merit backtracking alpha is a different quantity and acts on a different update. A run can have conservative inner steps and full outer steps, or vice versa.

### 14.3 Predictor-corrector: two directions with different jobs

A typical primal-dual predictor-corrector method first estimates a direction toward the unperturbed complementarity equations. It estimates how much complementarity could fall, then computes a centered correction including products such as `Delta_t_aff * Delta_lambda_aff` neglected by the first-order predictor.

The mean complementarity is `mu_bar=(t'lambda)/m`, with m inequalities. A common centering idea chooses sigma from the predicted ratio `mu_aff/mu_bar`, then targets `sigma*mu_bar`. This describes the mechanism; exact HPIPM formulas and conditional correction logic are version-specific. Predictor-corrector work is not an additional nonlinear SQP iteration.

### 14.4 Iterative refinement and robust factorization

When solving `K*w=b`, finite-precision factorization yields an approximate w. Iterative refinement computes the linear residual `r=b-K*w`, solves `K*Delta_w=r` using the available factors and updates `w <- w+Delta_w`. It targets linear-system accuracy. It does not change the physical OCP or count as another SQP iteration.

Cholesky-based operations are fast for suitable positive-definite systems, but forming certain matrix products can worsen conditioning. LQ-based factorization routes can avoid some loss of accuracy at additional cost. These are the kinds of choices bundled into HPIPM modes.

The inspected pinned HPIPM `x_ocp_qp_ipm.c` sets these low-level defaults before acados overrides:

| Detail | SPEED_ABS | SPEED | BALANCE | ROBUST |
|---|---:|---:|---:|---:|
| Absolute formulation flag | 1 | 0 | 0 | 0 |
| Corrector iterative-refinement maximum | 0 | 0 | 2 | 4 |
| LQ-factorization policy code | 0 | 0 | 1 | 2 |
| Initial barrier parameter | 10 | 10 | 10 | 100 |
| Low-level default QP iteration cap | 15 | 15 | 30 | 100 |
| Separate primal/dual step flag | 1 | 1 | 0 | 0 |

The LQ policy codes distinguish disabled, conditional and stronger LQ use; inspect the corresponding factorization path when diagnosing a specific numerical failure. SPEED_ABS uses an absolute formulation with a different residual-evaluation policy; it is not merely SPEED with a smaller tolerance. These details are internal policies, not all necessarily exposed as public MATLAB options.

**Critical override:** our OCP explicitly sets QP cap=100. Consequently BALANCE does not imply a cap of 30 for this project. The pinned acados wrapper also overwrites the low-level mode defaults for barrier initialization (mu0=1), minimum step (1e-8), residual limits and iteration/storage caps (50 at that wrapper layer), before later generated/project options take effect. Thus the mode-table mu0 and cap differences are not necessarily differences in the final executable. Resolved generated settings and explicit overrides must be considered together. This table explains mode differences, not final settings of every cache.

### 14.5 Outer tolerances versus inner tolerances

Imagine the outer stationarity residual is 1, but the current linearized model is only accurate to order 0.1 over the proposed movement. Solving that local QP down to 1e-12 may waste effort because the nonlinear-model error dominates. Near convergence, however, a QP solved only to 1e-3 may prevent the NLP reaching 1e-10.

A common inexact-Newton principle relates allowed inner residual to outer residual, conceptually `||r_QP|| <= eta_i*||r_NLP||`, with tighter eta_i as convergence approaches. This is an explanatory principle, not a claim that a particular adaptive strategy is enabled in this project. Inspect resolved QP tolerances/strategies instead of inferring them from the outer tolerance alone.

## 15. Condensing and Riccati algorithms

The linearized shooting dynamics can be written

$$
\Delta x_{k+1}=A_k\Delta x_k+B_k\Delta u_k+r_k.
$$

For two intervals:

$$
\Delta x_2=A_1A_0\Delta x_0+A_1B_0\Delta u_0+B_1\Delta u_1+A_1r_0+r_1. \tag{26}
$$

Substitution eliminates intermediate states, reducing equality-constrained dimensions while creating denser control coupling.

```text
Original: 40 short intervals with sparse coupling
    ↓ partial condensing
QP: 10 larger blocks with denser within-block coupling
    ↓ HPIPM
Condensed solution
    ↓ expansion
Original 40-interval direction and multipliers
```

`qp_solver_cond_N=10` is the condensed horizon length, not an SQP cap, prediction duration, or number of selected samples. Partial condensing is algebraically equivalent up to numerical effects when performed correctly; it does not intentionally change the original objective or constraints.

Riccati recursions exploit temporal structure instead of generic dense elimination. Classical versus square-root algorithms have different positive-definiteness requirements. Installed defaults set `qp_solver_ric_alg=1` and `qp_solver_cond_ric_alg=1`; actual generated options and method compatibility remain decisive. Reduced-Hessian positivity and full-Hessian positivity are different conditions.

Smaller condensed horizon does not always mean faster solving: denser blocks, cache behavior and factorization cost can outweigh reduced stage count.

### 15.1 Condensing a complete two-step problem

Take x0=1 and scalar dynamics `x1=x0+u0`, `x2=x1+u1`, with

$$
J=\tfrac12(u_0^2+u_1^2+x_1^2+x_2^2).
$$

Eliminate states: `x1=1+u0`, `x2=1+u0+u1`. Expanding gives

$$
J=1+\begin{bmatrix}2&1\end{bmatrix}
\begin{bmatrix}u_0\\u_1\end{bmatrix}
+\tfrac12\begin{bmatrix}u_0&u_1\end{bmatrix}
\begin{bmatrix}3&1\\1&2\end{bmatrix}
\begin{bmatrix}u_0\\u_1\end{bmatrix}.
$$

The off-diagonal 1 is the cost coupling created because both controls affect x2. Solving the two-variable condensed system gives `u0=-0.6`, `u1=-0.2`, then x1=0.4 and x2=0.2. The original formulation would yield the same solution; it kept more variables and sparse dynamics equalities. This calculation is algebra, not a controller solve.

### 15.2 Deriving the Riccati recursion

For linear dynamics and a quadratic cost-to-go `V_(k+1)(x)=0.5*x'P_(k+1)*x`, substitute `x_next=A*x+B*u` into current cost. Define

$$
\begin{aligned}
G_k&=R_k+B_k^\mathsf TP_{k+1}B_k,\\
L_k&=S_k^\mathsf T+B_k^\mathsf TP_{k+1}A_k,\\
u_k^*&=-G_k^{-1}L_k x_k,\\
P_k&=Q_k+A_k^\mathsf TP_{k+1}A_k-L_k^\mathsf TG_k^{-1}L_k.
\end{aligned}
$$

The last term is a Schur complement: it accounts for minimizing over u. Practical implementations use factorization/triangular solves instead of explicitly forming inverses. Interior-point QPs add inequality-dependent curvature contributions, but the temporal elimination principle remains.

For scalar A=B=Q=R=1 and terminal P=1, we obtain G=2, L=1, gain K=-0.5 and P_current=1.5. Future state cost increases the preference to act now, while input cost limits the action. This is an internal linear-algebra calculation, not a replacement feedback law for the nonlinear controller.

### 15.3 Classical versus square-root Riccati

Classical recursions manipulate matrices/Schur complements directly. Square-root recursions propagate factors such as `P=L*L'`, using factorization to exploit numerical structure. Positive-definiteness requirements differ: the acados interface documents full-space Hessian positivity for its square-root setting versus reduced-Hessian positivity for its classical setting.

In the example `H=diag(-4,2)`, equality d1=0 removes the negative direction, but a full Cholesky factor of H still fails because the first diagonal is negative. Algebraically valid reduced minimization does not imply that every full-space factorization can perform it. This is the conceptual reason to understand `qp_solver_ric_alg` and `qp_solver_cond_ric_alg` when experimenting with reduced-Hessian methods.

Changing algorithm can alter speed and numerical robustness even for algebraically equivalent QPs. A factorization failure should lead to a curvature/conditioning investigation, not an immediate claim of physical infeasibility.

## 16. Scaling and numerical conditioning

Suppose

$$
H=\operatorname{diag}(10^{-6},10^6),\qquad\kappa_2(H)=10^{12}.
$$

Such curvature disparity makes linear solves sensitive to roundoff. Mixed units, large penalty weights and nearly dependent constraints can worsen numerical conditioning.

For a coordinate change `z=D*zbar`, the transformed Hessian is `D'*H*D`. A carefully chosen coordinate scaling can improve conditioning without changing the physical optimization problem, provided objective, constraints, bounds and interpretation are transformed consistently.

Changing a weight alone changes the problem. Merely normalizing a plot does not improve the solver. Rescaling a constraint changes the corresponding multiplier and raw residual magnitude even when the feasible physical set stays the same.

**Practical consequence:** a stationarity residual of 1 is neither universally huge nor universally small without the scaling context. Compare to configured tolerances and inspect which variables/rows dominate.

### 16.1 Separate variable scaling, constraint scaling and cost changes

These operations can look similar in code but have different meanings.

**Variable coordinates:** let z=D*zbar, transform every equation consistently. Then `grad_zbar J=D' grad_z J` and `Hbar=D' H D`. This is the same physical problem in different coordinates.

For `H=diag(1e-6,1e6)`, choose `D=diag(1000,0.001)`. Then `D' H D=I`, condition number 1. The physical optimum is recovered by z=D*zbar; no preference between physical variables was intentionally changed.

**Constraint representation:** replace `g(z)<=0` by `gbar(z)=a*g(z)<=0`, a>0. The feasible set stays the same, while multiplier `lambdabar=lambda/a` preserves `lambda*g=lambdabar*gbar`. Raw inequality residual scales by a. Thus a raw multiplier of 100 and one of 1 may express the same sensitivity under different constraint scaling.

**Cost scaling:** multiplying all of J by a positive constant does not change its exact minimizers, but changes multipliers and stationarity scales. Changing only selected weights generally changes the optimal trade-off, not merely coordinates.

### 16.2 Why small linear residual does not always imply accurate direction

For `K*w=b`, perturbation sensitivity is governed by the condition number. Roughly, relative solution error can be amplified by `kappa(K)` times relative data/roundoff errors. With condition number 1e12, errors near 1e-16 can be amplified toward 1e-4 in unfavorable cases. This is a worst-case interpretation, not a prediction that every solve incurs that error.

Large slack penalties increase curvature and gradient scales in some directions. Tiny force weights occur in others. That combination warrants conditioning analysis, but weights alone do not determine the full KKT condition number: constraints, units, multipliers, condensing and barrier terms matter too.

### 16.3 Scaled plots are diagnostic aids, not a numerical repair

For readable comparisons use normalized physical margins, for example lateral exceedance divided by a meaningful road-width scale. Retain the native values and units. A dimensionless display can compare patterns but must not silently replace the actual solver's acceptance thresholds.

## 17. Warm and cold initialization

The inspected replay setup first resets the solver and installs the frozen problem. Then:

| Field | Cold initialization | Warm initialization |
|---|---|---|
| `X` | Repeat launch state at all nodes | Recorded incoming state guess |
| `U` | Stage feedforward controls | Recorded incoming control guess |
| `sl`, `su`, `pi`, `lam` | Reset fields, not recorded warm duals/slacks | Restore recorded incoming fields when available |
| Initial-state equality | Same launch `x0` | Same launch `x0`, reapplied after restoration |
| `P`, bounds, references | Same frozen problem | Same frozen problem |

Cold does not mean zero physical state or zero control. Complete warm initialization is only claimed when all required primal/dual fields actually exist.

```text
Earlier usable solution
    ↓ elapsed job ticks / shift steps
Shift horizon guesses
    ↓ re-anchor to launch state
Incoming warm iterate
    ↓ nonlinear solve
Returned iterate
```

Useful warm starts can have smaller dynamics defects, better active-constraint guesses and closer dual variables. Harmful warm starts can be stale, aligned to the wrong job, near a different obstacle-avoidance branch, or inconsistent with new bounds.

Initial large multipliers/slacks do not prove future advantage. Compare initial residuals and matched per-iteration behavior on the same frozen problem when that experiment is authorized. Nearby recorded scenes are observational comparisons, not identical-input trials.

`pi_init` and `lam_init` are guesses for multipliers. They do not force those values to remain fixed. `slacks_init` likewise does not preselect the final physical violation.

### 17.1 How a warm state guess changes the first QP

For dynamics `x_next=x+u`, cold guess x=2, u=0, x_next=2 has zero defect. A warm guess x=2, u=-1, x_next=1 also has zero defect and is closer to the scalar optimum derived in Chapter 9. A stale shifted guess x=2, u=-1, x_next=0 has defect 1; the first QP must repair that mismatch as well as reduce objective.

Small defect is useful but insufficient: the first cold guess is dynamically consistent yet can still be far from a low-cost solution. Conversely a nearly optimal shifted guess may have a modest launch mismatch that one update repairs cheaply.

### 17.2 Warm duals affect more than an output table

For exact Hessians, pi and lambda enter multiplier-weighted curvature directly. A changed incoming multiplier can therefore change the first QP Hessian even when X and U are identical. In a Gauss-Newton setup, this exact-curvature channel is omitted, although dual initialization still matters to stationarity and numerical updates. Which information reaches the inner QP initialization depends on its separate warm-start policy.

NLP warm start and HPIPM QP warm start are different layers. Supplying recorded `init_x/init_u/init_pi/init_lam` does not, by itself, establish the policy for reusing the preceding QP's interior-point iterate. Check `qp_solver_warm_start` and first-QP initialization options before attributing speedups to that mechanism.

### 17.3 Why shifting multipliers requires constraint identity

Shifting one horizon interval generally maps a previous stage k+1 to new stage k. But stage zero can have different bound dimensions and multiplier structure because x0 is fixed. A terminal stage can lack the path constraints present at earlier stages. Multipliers cannot always be shifted by treating a packed vector as an undifferentiated time series.

Obstacle identities and lower/upper sides must also remain consistent. A large multiplier for obstacle 1 should not silently become the guess for obstacle 2 after actor ordering changes. These are reasons to inspect full row identities together with job ticks, not simply the norm of lamInit.

## 18. Residuals, status and stopping

For the sign convention in Chapter 9, conceptual residuals are

$$
\boxed{
\begin{aligned}
r_{stat}&=\|\nabla_z\mathcal L\|_\infty,\\
r_{eq}&=\|c(z)\|_\infty,\\
r_{ineq}&=\|[g(z)]_+\|_\infty,\\
r_{comp}&=\|\lambda\odot g(z)\|_\infty.
\end{aligned}} \tag{27}
$$

These are teaching definitions. acados computes structured bound/slack residuals in its own sign/storage convention. Dual-feasibility requirements and finite-value checks also matter; four scalars are not the entire state of a solver.

| Residual | Meaning of a large value | Common next inspection |
|---|---|---|
| Stationarity | Objective and constraint-gradient forces do not balance | Scaling, Hessian, multipliers, steps |
| Equality | Predicted trajectory violates shooting equalities | Initial defects, integration, step acceptance |
| Inequality | Bounds including modeled soft slack are violated | Exact bound/slack row and finite inputs |
| Complementarity | Constraint gap and multiplier pairing is inconsistent | Activity, dual initialization, IPM progress |

An infinity norm reports the worst component; it does not identify it. Log or inspect stage/row data to locate the cause. A small residual for a wrong model is still a small residual for a wrong model.

### Termination

Online source requires each NLP residual to meet `1e-6`; reference source sets `1e-10`. In the project reference routine, finite outputs with status 0 or 2 are additionally classified by maximum residual:

| Project reference class | Rule |
|---|---|
| `resolved` | Maximum absolute final residual <= 1e-10 |
| `ref_loose` | Above 1e-10 and <= 1e-8 |
| `unresolved` | Acceptance conditions not met, including nonfinite/failing cases |

`ref_loose` is a project acceptance category, not an acados success status.

Common acados status values include 0 success, 1 NaN detected, 2 maximum iterations, 3 minimum step, 4 QP failure and 7 timeout. Decode against the pinned status definitions and wrapper context; HPIPM's own numeric statuses are a different namespace. [R5; pinned status header]

> **Important**
> Status 2 does not by itself mean unsafe or useless; status 0 does not certify real-world safety or a global optimum. Inspect residuals, original constraint violation, finite outputs and the command-acceptance policy.

Stored residual/statistics rows, completed SQP updates and iterate arrays can differ in length. In particular, a failed QP may leave a final statistics entry without a new valid iterate. Pair using explicit iteration indices, not array position assumptions. Maximum-iteration residual evaluation is explicitly enabled for dedicated offline profiles.

### 18.1 Calculate all four residuals on a tiny problem

Use `min 0.5*(y-3)^2`, `y<=1`. Let g=y-1. At trial y=0.9 and lambda=1:

- Stationarity: `|y-3+lambda|=1.1`.
- Inequality violation: `max(y-1,0)=0`.
- Complementarity magnitude: `|lambda*(y-1)|=0.1`.
- There are no equalities in this scalar example, so that category is zero.

The iterate is feasible but is not optimal. At y=1 and lambda=2, all these residuals are zero. At y=1.1 and lambda=1.9, stationarity is zero but inequality violation is 0.1 and complementarity magnitude is 0.19. Therefore any one residual alone can be misleading.

For a soft lower road constraint, `g=emin-e-sl`, using e=-2.35 and sl=0.60 with emin=-1.75 gives g=0. Its inequality residual can be zero despite a 0.60 m original bound exceedance. The stationarity equations must additionally balance the large slack-penalty gradient; satisfying softened feasibility is only part of the work.

### 18.2 Tolerance is a componentwise stopping requirement, not a universal accuracy unit

Suppose final residuals are `[5e-7,2e-7,0,8e-7]`. They meet four thresholds of 1e-6 but do not meet 1e-10. The same candidate can be an online success and fail the tight reference criterion. It is not contradictory; the requested standard differs.

If one component stalls at 2e-9 while others reach 1e-12, a 1e-10 reference stop may keep iterating while the project may classify the resulting finite candidate as `ref_loose`. First locate the stalled component and its scaling; simply increasing the cap is not guaranteed to help.

### 18.3 Diagnose patterns, not just final magnitudes

| History pattern | Plausible explanation | Evidence that distinguishes it |
|---|---|---|
| Equality falls, stationarity stays high | Feasibility is repaired before optimality; poor curvature/duals may remain | Steps, gradients, QP residuals |
| All residuals plateau at a small floor | Precision/scaling/integration derivative or QP tolerance limit | Dominant row, conditioning, resolved tolerances |
| Residuals oscillate with large steps | Local-model mismatch, branch changes, unsuitable step policy | Iterate traces, alpha, active rows |
| Complementarity dominates | Active-set transition or inaccurate primal/dual pairing | Slack-gap/multiplier products |
| Single sudden spike | Changed problem data, failed QP, bad step or mismatched logging | Native job identity and per-iteration status |

These are hypotheses, not diagnoses from a shape alone. A log plot suppresses sign and can hide unavailable entries; inspect the raw data when deciding what happened.

## 19. Time and computational effort

```text
One MATLAB solve call
├── Interface overhead
└── Native solver work
    ├── Functions, derivatives and integration sensitivities
    ├── Hessian/regularization
    ├── Condensing
    ├── QP solve
    ├── Expansion and globalization evaluations
    └── Residual/termination evaluation
```

The wrapper records:

| Project field | Source | Meaning |
|---|---|---|
| `Iterations` | `sqp_iter` | Outer SQP iteration count |
| `Statistics` | `stat` | Outer history including residuals and QP information |
| `Time_s` | `time_tot` | Native total solver time |
| `QpTime_s` | `time_qp_sol` | Reported QP-solution timing |
| `LinearizationTime_s` | `time_lin` | Linearization timing |
| `CallTime_s` | Host timer around `solve()` | MATLAB/MEX call wall time, excluding later readout |

Timing subfields can be nested or have version-specific scope. Do not assume they are disjoint or sum exactly to `time_tot` without checking their implementation.

The 0.05 s controller period is not a command to the optimizer to integrate wall time. It is a model/control timing setting. A 2 s prediction horizon is not a 2 s execution allowance. A 2 ms timeout is another separate quantity.

Desktop timings cannot certify SCALEXIO deadlines. Warm-up, CPU load, compilation, logging, interface overhead and sample difficulty affect measurements. Summaries should include status and tail timing, not only medians.

### 19.1 Timeouts: when does the solver notice the budget?

The pinned SQP code compares a time budget against accumulated time plus an estimate of another iteration's work. For the `ZERO` heuristic the predicted extra work is zero; it does not mean zero actual work and does not disable the deadline. Other heuristics can estimate upcoming work from previous iteration timings.

Illustration: with budget 2 ms and one noninterruptible iteration taking 3 ms, a boundary check may only detect the overrun after that work. A heuristic estimating 1.2 ms for another iteration can stop earlier when only 0.8 ms remains. These are conceptual timing examples; exact check placement is a pinned implementation detail.

Thus `timeout_max_time=0.002` is not a hardware-enforced 2 ms worst-case execution guarantee. Callback costs, factorization granularity and platform overhead matter. Timeout behavior and controller usability must be evaluated separately when actual tests are authorized.

### 19.2 Why twice as many iterations need not mean twice the time

Iteration work varies with QP inner iterations, factorization paths, backtracking trials and derivative evaluation. A difficult QP in one SQP iteration may cost more than several easy SQP iterations. Derivative generation/compilation is a separate build cost and should not be included in steady-state solve-time comparisons.

A mean or median of per-recording medians is not the pooled median over all samples. The maximum of per-recording P95 values is not the pooled P95 either. Preserve raw paired sample timing when making statistical research claims; summary tables can show ranges of recording-level statistics as long as they say so.

## 20. Project solver-profile comparison

| Setting | Online/replay | Reference MIRROR | Reference PROJECT |
|---|---|---|---|
| NLP solver | SQP | SQP | SQP |
| Hessian | Gauss-Newton | Exact cost/dynamics/constraints | Same |
| Regularization | CONVEXIFY | MIRROR | PROJECT |
| Explicit regularization epsilon | Not overridden by OCP source | 1e-8 | 1e-8 |
| Globalization | Fixed step, alpha=1 | Merit backtracking | Merit backtracking |
| Maximum SQP iterations | 200 baseline; requested cap at runtime | 500 | 500 |
| NLP tolerances | 1e-6 each | 1e-10 each | 1e-10 each |
| QP solver | Partial-condensing HPIPM | Same | Same |
| QP iteration cap | 100 baseline | 100 unless separate variant | Same |
| Condensed horizon | 10 | 10 | 10 |
| Integrator | ERK, four stages, one step | Same | Same |
| Physical OCP | Five-state controller | Same frozen OCP | Same frozen OCP |

Installed MATLAB defaults are `hpipm_mode=BALANCE` and `reg_epsilon=1e-4`; source-generated profiles inherit defaults unless overridden. Saved generated settings are the authority for a particular executable. These are not claims about every historical cache.

Separate test variants are `test_timeout` (2 ms, ZERO heuristic), `test_no_regularize` (NO_REGULARIZE) and `test_cost` (one interval, zero terminal weight). A test variant must not silently mutate the online solver. A timeout is not a hard preemptive real-time watchdog; detection granularity and heuristic behavior depend on the installed solver implementation.

### Which settings change what?

| Change | Primary mathematical effect |
|---|---|
| Tracking/slack weights, constraints, horizon | Changes the optimization problem |
| Initial guesses | Changes numerical starting point |
| Hessian choice/regularization | Changes local curvature/search model |
| Globalization | Changes step acceptance and size |
| QP algorithm/mode/tolerances | Changes local subproblem solution process |
| Condensing | Changes linear algebra representation |
| NLP tolerance/cap/timeout | Changes when computation stops |
| Integration settings | Changes the discrete prediction map and derivatives |

## 21. Understanding the S3b studies

```text
Frozen recorded problem
├── Online replay → history under online settings
│   ├── Cap study → effect of limited SQP effort
│   ├── Refinement → further optimization from a saved full iterate
│   └── Reference → continuation and permitted reference route
│       ├── MIRROR
│       └── PROJECT
├── Labels → first-input closeness to accepted reference
├── Descriptors → scene/initialization/history features
└── Checks → specific mathematical or implementation assertions
```

MIRROR and PROJECT differ in numerical regularization; PROJECT does not mean projecting the vehicle path onto a road. MIRROR does not mean mirroring online settings.

An independent cap-3 solve and the third stored iterate of a cap-200 solve require a prefix-equality check before being treated as interchangeable evidence. Keep problems, initialization and relevant settings matched.

Refinement starts from an already computed iterate. A reference may use continuation or another permitted route. Reference timing in a summary may cover only the accepted solve, not the total route including earlier attempts.

First-input error labels use a scaled distance of the form

$$
\epsilon_i=\|D_u(u_0^{(i)}-u_{0,ref})\|,\qquad
l_{needed}=\min\{i\ge0:\epsilon_i\le\tau\}. \tag{28}
$$

Use the project's actual input scaling and norm from its label routine; this equation states the concept, not an invented replacement implementation. The current target is 0.01 in that convention. `l_needed_plus` restricts the search to positive iterations.

A label hit says the first input meets that target; it says neither that the full trajectory matches nor that KKT convergence occurred. Missing finite labels need reasons: unresolved reference, no hit in retained history, or other missing evidence.

Descriptors do not solve the optimization problem. The temporary activity proxy uses recorded incoming guesses where returned activity data are unavailable; it is not actual returned-solution activity. See the project's activity-data policy before interpreting it.

### Checks and the question each asks

| Check | Diagnostic question |
|---|---|
| 01 | Are caps and termination handled correctly? |
| 02 | Does an isolated timeout test terminate and report correctly? |
| 03 | Do replay and genuinely logged returned outputs match on a matched problem? |
| 04 | Are iteration prefixes reproducible under the required conditions? |
| 05 | Are labels reproducible from their evidence? |
| 06 | Does failure handling behave as specified across failure traces? |
| 07 | Are cost values, units and scaling consistent? |
| 08 | Are costate signs consistent with local value sensitivity? |
| 09 | Do residual definitions map correctly to logged statistics? |
| 10 | Do MIRROR/PROJECT results provide the required reference coverage? |
| 11 | Are the relevant plant/ASM state relationships consistent? |
| 12a/12b | How do reference refinement speed and contraction behave in their eligibility sets? |
| 13 | How sensitive are specified outcomes to regularization? |

This is a conceptual map, not a claim that every check has complete passing evidence. Assignment coverage, eligibility and available telemetry remain separate from tutorial explanations.

### 21.1 What a reference comparison is actually testing

MIRROR and PROJECT start with the same declared physical OCP but may take different numerical paths. Compare accepted reference coverage first, then cost, first input, trajectories, residuals, active constraint patterns and work on paired records. A lower cost from an unconverged/infeasible candidate is not evidence of a better accepted solution.

If both are well converged but differ, the nonconvex problem may have multiple local solutions. Tight residuals establish local consistency, not which branch is globally best. If only one profile has saved output, reference-method comparison is incomplete even if its own sample coverage is high.

### 21.2 Costate-sign check as a finite-difference experiment

For the convention in Chapter 9, the scalar example has optimal value `V(x0)=0.25*x0^2`; at x0=2, derivative is 1, matching pi=1. A central difference estimates

$$
\frac{\partial V}{\partial x_{0,a}}
\approx\frac{V(x_0+\delta e_a)-V(x_0-\delta e_a)}{2\delta}.
$$

Choose delta large enough to exceed solve/roundoff noise but small enough to remain local. Active-set or branch changes can break the smooth comparison: they are why eligibility conditions matter. Bounds/parameter conventions and fixed-x0 multipliers must be accounted for when connecting the actual acados costate sign to this teaching derivation.

### 21.3 Why sample selection must not silently become outcome selection

Selecting candidates from recorded scene/initialization data asks where warm information might help. Selecting only samples after discovering that warm won asks about a favorable subset. Both can be useful for different purposes, but the selection rule and population must be disclosed. Keep warm wins, ties, cold wins and unresolved cases visible in overall comparisons. Neither large lamInit nor nonzero slackInit alone guarantees warm advantage.

## 22. How to analyze histories and make graphs

| Plot | Axes/content | Interpretation |
|---|---|---|
| Four residual histories | SQP iteration vs residual, log y | Which condition improves or stalls? |
| Initial/returned trajectories | Stage time vs each state/control | What changed from initialization? |
| Constraint margins/slacks | Stage vs original margin and sl/su | Physical relaxation versus numerical infeasibility |
| Multiplier heatmap | Constraint identity by horizon stage | Where dual importance/activity concentrates |
| Dynamics-defect heatmap | State equation by stage | Where trajectory consistency is poor |
| Step-length history | SQP iteration vs alpha | Repeated globalization shortening |
| QP iteration/status history | SQP iteration vs QP work | Inner-solver difficulty |
| Objective and violation | Separate aligned axes | Trade-off or stagnation, without hiding scales |
| Paired warm/cold plot | Matched sample pairs | Advantage, ties and regressions |
| Timing distribution | ECDF/box/violin plus statuses | Typical and tail performance |

Do not connect nonconsecutive recorded samples as though acquisition were continuous. Distinguish native timestamp, launch-relative time and stage time `k*Ts`. Mask unavailable values; never silently replace missing trajectories with zeros.

For residual plots retain raw zero values in data; use a documented display floor only for log rendering. For signed pi use a diverging color scale or symmetric-log transform. For nonnegative lambda/slacks use consistent scales across compared panels. Constraint rows with different units should not share an unexplained color magnitude.

An informative sample page should contain: problem identity; launch state; exact settings; initial and final residuals; original margins; slacks; mapped multipliers; SQP/QP status; first-input history; timing; and evidence limitations.

## 23. Worked recording interpretations

The following values were reported by earlier read-only inspection of `batch_20261208_210805_472_attempt_001.mf4`. They were not regenerated for this handbook, and their interpretation has explicit limits.

### A. Lateral-bound excursion

At native time 7.023982763 s, measured `e=-2.564131 m`, with logged limits `[-1.75,5.25] m`. The measured lower exceedance is about 0.814131 m. Recorded output lower lateral slack at stage zero is 0.601931 m, and its maximum across the horizon is 0.666473 m at stage 3.

These values need not match: measured position at a logging timestamp and a returned solver stage-zero prediction may correspond to different launch/completion events. Establish job alignment before interpreting the difference as a dynamics or slack bug.

Status is 2 with 200 SQP iterations; reported residuals are approximately stationarity 48315.6, equality 5.27e-4, inequality 2.22e-16 and complementarity 0.0223. The correct interpretation is nonconvergence with softened constraints, not proof that the optimizer found a globally cheapest right-hand route.

### B. First packet after Running

Running begins at 0.790668641 s; the first logged input packet is at 0.797244810 s. The packet contains `vx=8.331723 m/s`, initial speed error about -0.001610 m/s, and a parameter-block reference speed of 30 m/s. These may indicate inconsistent reference construction or stage/packet alignment; inspect ownership and update timing before asserting a cause.

Its Fellow traffic array and obstacle center fields are zero. That is insufficient evidence of the physical obstacle position. Do not compute an "actual initial obstacle distance" by treating absent initialization as a real obstacle at station zero.

The next retained populated packet at 2.104450 s has stage-zero station parameter 26.956911 m and obstacle-1 station 45.004356 m: along-station separation 18.047445 m. At equal lateral position, subtracting the longitudinal safety semi-axis 6.71 m gives 11.337445 m of axial ellipse clearance. This is neither a bumper gap nor an independently measured physical distance.

### C. Small slacks and large lambda

At the first packet, maximum initial slack is about 2.4e-14 while maximum absolute incoming lambda is about 1e6. Equation (17) explains why this may be compatible with the linear slack penalty. The maximum alone does not identify which constraint row it belongs to or whether initialization is good.

## 24. Debugging trees

```mermaid
flowchart TD
    A[Unexpected solver result] --> B{Inputs finite and correctly mapped?}
    B -->|No| C[Inspect dimensions, units, indices and reference ownership]
    B -->|Yes| D{QP failed?}
    D -->|Yes| E[Inspect QP status, conditioning, Hessian and linearization]
    D -->|No| F{Residuals meet tolerances?}
    F -->|No| G[Inspect residual histories, caps, steps and initial defects]
    F -->|Yes| H{Physical behavior still unexpected?}
    H -->|Yes| I[Inspect modeled cost, soft bounds, geometry and output alignment]
    H -->|No| J[Interpret result within its evidence scope]
```

### Large stationarity, small inequality residual

1. Check softened versus original constraints.
2. Inspect slack penalties, active-row multipliers and units.
3. Inspect objective scaling and Hessian strategy.
4. Inspect accepted step lengths and QP progress.
5. Check that the residual belongs to the returned iterate being plotted.

### Warm worse than cold

1. Verify identical frozen problem and settings.
2. Verify incoming guesses, not shifted guesses substituted as returned solutions.
3. Compare initial dynamics defects and active-row patterns.
4. Check job shifts and launch equality reapplication.
5. Consider different local obstacle-avoidance branches; warm starts can preserve the wrong branch.

### Tight reference tolerance repeatedly reaches cap

Separate genuine slow progress from a numerical floor. Inspect which residual stalls, its scale, tiny accepted steps, QP accuracy and regularization. More iterations alone may not improve a residual floor. Do not loosen acceptance criteria silently to manufacture a reference.

## 25. Source and signal map

All paths below are relative to this project checkout. Read source and saved resolved settings rather than changing files to follow this tutorial.

| Topic | Source |
|---|---|
| Controller dimensions/weights/limits/pinned version | [controller_config.m](../../config/controller_config.m) |
| Nonlinear dynamics | [vehicle_rhs.m](../../src/+ecu/+model/vehicle_rhs.m) |
| Cost and model expressions | [vehicle_model.m](../../src/+ecu/+model/vehicle_model.m) |
| Parameter order | [parameter_layout.m](../../src/+ecu/+control/parameter_layout.m) |
| Feedforward | [feedforward.m](../../src/+ecu/+control/feedforward.m) |
| Constraint expressions | [constraint_expressions.m](../../src/+ecu/+control/constraint_expressions.m) |
| Bound construction | [constraint_bounds.m](../../src/+ecu/+control/constraint_bounds.m) |
| OCP/numerical settings | [ocp_nmpc_setup.m](../../src/+ecu/+control/ocp_nmpc_setup.m) |
| Cold state/input guesses | [initial_guess.m](../../src/+ecu/+control/initial_guess.m) |
| Runtime replay inputs | [replay_setup.m](../../src/+ecu/+offline_analysis/replay_setup.m) |
| Build/profile overrides | [create_solver.m](../../src/+ecu/+offline_analysis/create_solver.m) |
| Solver output wrapper | [solve_record.m](../../src/+ecu/+offline_analysis/solve_record.m) |
| Reference acceptance | [reference_solve.m](../../src/+ecu/+offline_analysis/reference_solve.m) |
| Isolated test variants | [testVariant.m](../../src/+ecu/+s3b/+offline_tools/testVariant.m) |
| Temporary activity interpretation | [Activity-data policy](../data-and-analysis/S3B_ACTIVITY_DATA_POLICY.md) |
| Scientific requirements | [Requirements](../references/requirements.md) |
| Selected implementation baseline | [Baseline and deviations](../references/implementation-baseline-and-deviations.md) |

Packed returned slack order is five lower entries then five upper entries per stage, stages 0-39. Lateral slack is row 3: zero-based flattened offsets `10*k+2` lower and `10*k+7` upper. Do not transfer this rule to `lam`: that array includes other bound categories and has stage-dependent dimensions. Decode lambda using the generated dimensions and actual constraint ordering.

### Read existing data without solving

```matlab
% Read an already saved replay container. This does not call a solver.
saved = load(replayFile, "result");
measurement = saved.result.Measurements;
output = measurement.Outputs{sampleRow, startColumn};

% sampleRow is a container row; use RecordIndices to identify the source sample.
sourceSample = measurement.RecordIndices(sampleRow);
status = output.Status;
sqpIterations = output.Iterations;
nativeTime_ms = 1000 * output.Time_s;
statistics = output.Statistics;
lowerLateralSlack = output.LowerSlack(3, :);
```

Check the corresponding saved error entry and output validity before using these values. An empty cell is not a zero-cost or zero-iteration solve. Final reference residuals are available as `FinalResiduals` in reference-solve outputs; replay `Residuals` is a history matrix in the current wrapper.

## 26. Self-check questions

1. **Does a small inequality residual mean no road-bound violation?** No. The inequality includes allowed physical slack.
2. **Does large lambda prove a large violation?** No. A tight active constraint can have zero violation and a large multiplier.
3. **Is cold initialization entirely zero?** No. State guesses repeat the launch state and input guesses use feedforward.
4. **Does PROJECT keep the vehicle on the road?** No. It is a Hessian regularization method.
5. **Does globalization find the global optimum?** No. It controls step acceptance to improve convergence behavior.
6. **Is 200 iterations a QP cap here?** The baseline 200 is an outer SQP cap; the baseline QP cap is 100 per inner solve.
7. **Can exact Hessians be indefinite?** Yes, through nonlinear dynamics/constraint curvature and multipliers.
8. **Does increasing penalties always improve behavior?** No. It changes trade-offs and can worsen conditioning; nonconvergence or wrong geometry needs separate diagnosis.
9. **Does changing cond_N change the physical preview?** No. It changes QP representation, not the original horizon.
10. **Does l_needed=2 mean full convergence in two iterations?** No. It means the first-input accuracy target was first met there.
11. **Can a warm start be worse?** Yes: stale, misaligned or wrong-branch initializations can hurt.
12. **Can source settings prove the historical binary settings?** No. Use matched build provenance/generated options.

## 27. Glossary and references

| Term | Meaning |
|---|---|
| Primal | Optimization variables representing candidate states, controls and physical slacks |
| Dual | Constraint multipliers |
| Feasible | Satisfies the specified constraints to a stated tolerance |
| Stationary | Lagrangian gradient balances locally |
| Active constraint | At its relevant bound under a defined numerical tolerance |
| KKT | First-order optimality conditions, subject to assumptions |
| NLP | Nonlinear program |
| SQP | Sequential quadratic programming |
| QP | Quadratic program |
| IPM | Interior-point method |
| Hessian | Matrix of second derivatives |
| Jacobian | Matrix of first derivatives of a vector function |
| Regularization | Modification to improve numerical suitability/curvature |
| Globalization | Step-selection framework to improve convergence away from a solution |
| Condensing | Elimination/grouping using dynamics structure |
| Riccati recursion | Structured factorization/backward-forward computation for OCP systems |
| Defect | Mismatch in a shooting/dynamics equality |
| Residual | Numerical measure of an unsatisfied equation/condition |
| Frozen record | Fixed problem and initialization data for a reproducible solve |
| Reference | Accepted high-accuracy comparison solution, not a guaranteed global optimum |

### Authoritative reading

- **R1.** [acados framework paper](https://publications.syscop.de/Verschueren2021.pdf): architecture, structured optimal control and numerical modules.
- **R2.** [Official acados option reference](https://docs.acados.org/python_interface/): current explanations of Hessians, regularization, globalization and QP options. Live documentation may differ from the pinned release; use the installed source for version-specific defaults.
- **R3.** [Frison and Diehl, HPIPM paper](https://arxiv.org/abs/2003.02547): structured QPs, interior-point methods and condensing.
- **R4.** [HPIPM repository and reference guide](https://github.com/giaf/hpipm): implementation and algorithm detail.
- **R5.** [Official acados troubleshooting guide](https://docs.acados.org/troubleshooting/index.html): inspect status, residuals, initialization and QP diagnostics.
- **R6.** [Project-pinned acados source](https://github.com/acados/acados/tree/d9d0ba2e8f127855119d38874af8a9570df1d8e5): verify exact version behavior, including interface options, structured residual computations and status definitions.


### Additional derivation and implementation sources

- **R7.** [Verschueren, Zanon, Quirynen and Diehl: sparsity-preserving convexification](https://cdn.syscop.de/publications/Verschueren2017.pdf). Use the paper for the algorithm and its assumptions; distinguish it from the limitations stated by the pinned implementation.
- Pinned acados `acados/ocp_nlp/ocp_nlp_reg_convexify.c`: backward transfers, Schur-complement construction, projection fallback and dynamics-equality limitation.
- Pinned acados `interfaces/acados_template/acados_template/acados_ocp_options.py`: reduced-Hessian compatibility requirements and documented option meanings.
- Pinned HPIPM `external/hpipm/ocp_qp/x_ocp_qp_ipm.c`: mode defaults and internal numerical policy fields.
- Pinned acados `acados/ocp_qp/ocp_qp_hpipm.c`: mode selection and option override layer.
- Pinned acados `acados/ocp_nlp/ocp_nlp_sqp.c`: timeout checks and estimation heuristics.

The expanded numerical examples are analytic teaching problems, not newly generated controller results. Added 9 December 2026 after a depth review. Topics expanded: multiplier sensitivity/costates, obstacle linearization, exact curvature, every listed regularization method, merit/SOC/funnel logic, HPIPM internals and modes, condensing/Riccati, scaling, warm-dual effects, residual diagnosis, timeouts and S3b interpretation.

### Future PDF design contract

Use blue theory headings, teal worked examples, amber interpretation cautions and purple controller-specific boxes. Give equations numbers and boxed key results. Convert Mermaid diagrams and analytic examples to sharp, labeled figures. Use grayscale-safe distinctions, chapter navigation, a symbol index, readable page breaks and references. The current file supplies content and diagram specifications; no printable PDF or publication-quality graph rendering has been produced yet.

### Scope and maintenance

This document explains the retained five-state baseline; it does not authorize changing equations, penalties, solver settings, data selection or acceptance criteria. When project settings change, update the relevant profile table and source evidence. Keep historical observations distinct from newly verified results. Next editorial step: review technical depth and examples with the reader, then typeset and inspect the PDF after authorization.
