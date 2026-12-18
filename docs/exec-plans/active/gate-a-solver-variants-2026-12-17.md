# Gate A solver variants and build workflow — 2026-12-17

## Purpose

Provide one explicit build workflow for two instrumentations of the same fixed-work Gate A solver: `full_iterates` for PC diagnostic validation and `no_iterates` for SCALEXIO timing. Keep caches, S-function names, build evidence and numerical results distinguishable. This plan authorizes no deployment or measured target session.

Requirements: A12/A14/S4/S6 in [requirements](../../references/requirements.md). Preserve the [selected baseline](../../references/implementation-baseline-and-deviations.md), including retained DEV-01 five states, DEV-02 N40/Ts=0.05 and DEV-03 physical inputs. These changes affect instrumentation/build interfaces, not the OCP, initial-guess convention or numerical baseline. The convention check remains on hold.

## Progress

- [x] Inspect current factory: createTimingSolver always enables store_iterates and fingerprints StoredIterates=true.
- [x] Inspect template: seven full-history ports are conditional on store_iterates; dedicated target currently has 34 outputs.
- [x] Define systematic build/switch design below.
- [ ] Implement variants and one entry script.
- [ ] Build and verify both PC/MEX interfaces.
- [ ] Verify numerical equivalence, caps and regeneration.
- [ ] Prepare and verify no-iterate Linux dependency package and target switch.
- [ ] Document frozen build selection in acquisition/session manifests.

## Variant contract

| Property | full_iterates | no_iterates |
| --- | --- | --- |
| Purpose | PC diagnostics and intermediate-iterate analysis | Fixed-work timing measurements |
| Model, cost, constraints, horizon, units | Identical baseline | Identical baseline |
| Tolerances / minimum step norm | 1e-20 / 0 | 1e-20 / 0 |
| Runtime cap | Same round/clamp [1,200], verified at 1/3/5/10 | Same |
| Initialization | Same frozen fields; lam=0 for A14 replay | Same |
| store_iterates | true | false |
| Full trajectory extraction/copying | Enabled | Absent from compiled generated code |
| S-function outputs | 34 | 27 |
| Output ports 1..27 | Existing default order, pi_all at port 4 | Exactly the same order and dimensions |
| Output ports 28..34 | x/u/pi/lam/sl/su histories and valid history length | Absent |
| Statistics/residual/QP history ports 14..16 | Retained | Retained initially; no claim of zero instrumentation overhead |

`no_iterates` means no full SQP iterate storage/extraction. It does not mean no logs, no solver statistics, or a cold start. Removing residual/statistics instrumentation would be a separate reviewed variant; do not change it silently.

## Public entry point and files

Create `scripts/s4/gate_a/run_build_gate_solver.m`, following the existing scripts-with-inputs convention:

```matlab
% PROPOSED INTERFACE — not implemented yet
variant = "no_iterates";      % "full_iterates" or "no_iterates"
allowBuild = true;
compileSFunction = true;
prepareLinuxRegistration = true;
```

The script reads the prepared configuration once, calls one maintained build function and displays an explicit summary: variant, model/S-function name, cache root, store_iterates value, output count, backend libraries, build ID and verification state. Switching this one variant value selects the workflow. Expensive build permission remains explicit.

Extend the existing `ecu.s4.gate_a.createTimingSolver` with a validated Variant option rather than duplicating OCP construction. Preserve existing callers with the legacy full-iterate default and retain all current cache folders untouched. The new entry script always supplies Variant explicitly; no inference from a model name, path order or currently loaded MEX.

Add a small build orchestration helper only if needed to own S-function compilation, cap patching, Linux registration and verification. Keep calculations separate from orchestration and the interface-switch helper. Do not regenerate entire Simulink models to switch a solver.

## 1. Separate identities and cache locations

Use distinct model names and folders, for example:

- eo_gate_full_pc / eo_gate_full_target
- eo_gate_timing_pc / eo_gate_timing_target_min

Freeze exact names during implementation and publish them in the summary/README. Each owns its native solver/MEX wrappers, c_generated_code, optional S-function MEX, JSON, build record and target-registration manifest. The current legacy eo_gate_timing and eo_gate_timing_target caches remain protected and identifiable as legacy full-iterate builds.

Include Variant, StoreIterates, TargetInterface, numerical configuration, factory/template/patch sources, acados/toolchain identity and dependency hashes in the cache signature. A changed variant cannot reuse another variant's build record. AllowBuild=false either reuses a matching cache or fails clearly. Never overwrite a matching other-variant folder or silently switch to an ordinary controller cache.

## 2. Generate instrumentation at build time

Set store_iterates from Variant before generation; update the saved build settings from the same value. Retain the same evaluate-residual-at-max-iter setting in both for an interpretable comparison.

Review all conditional template blocks, not only output declarations. For no_iterates verify that get_iterate calls, trajectory buffers, full-history extraction loops and bulk NaN/zero initialization for those histories are not compiled. Confirm no unguarded reference to absent history ports/storage remains. Only enabled output dimensions may be touched.

Keep the maintained reset-status calculation based on enabled standard outputs. Apply and preserve the maintained A14 cap patch in both variants, before compiling their S-functions. Generated code must clamp/round finite cap requests as specified and reject nonfinite values explicitly. Regenerate once to prove fixes survive generation.

Acceptance: generated C/API and port manifest agree; full build has 34 outputs, timing build 27; first 27 agree exactly; no history arrays/copy loops exist in the timing source after rendering. No solver mathematics/options drift between variants.

## 3. Compile and package explicitly

Build the Windows native solver and S-function MEX for each variant. Run make_sfun from its own source folder; verify MEX existence and resolved absolute path, not just the factory's success print.

For SCALEXIO register each selected variant's own generated solver sources and headers with the verified Linux acados/HPIPM/BLASFEO .a archives. Keep host include/library paths out of target registration. Reuse the maintained Gate registration logic instead of another ordinary-controller hook. Correctly install the hook under rtwmakecfg.m next to the selected MEX; name-only copying must not break mfilename-based lookup. Save dependency hashes/provenance.

Acceptance: build summary distinguishes Windows host simulation from Linux target dependencies. Target packaging/linking remains a separate verified step; a Windows MEX success is never called a completed SCALEXIO build.

## 4. Safe model switch

Provide one explicit switch operation, proposed `ecu.s4.gate_a.selectSolverVariant(model, variant)`. It reads the variant manifest; it does not guess ports.

- Require a stopped model; preserve unsaved edits and a recoverable baseline before interface edits.
- Verify the chosen MEX/path and build settings.
- Change only the target copy's solver block name and obsolete history connections. Preserve the enabled-subsystem execution gate, driver, controls and ports 1..27.
- In no_iterates mode remove only connections/terminators for ports 28..34. None of them feeds a control/lifecycle dependency in the present target model; verify that before removing anything.
- When restoring full_iterates, add explicit history terminators or diagnostic sinks without moving ports 1..27. Retain full state/input/pi/slack outputs required for validation.
- Keep the PC diagnostic model on the full variant. Never silently repoint it when selecting the target timing variant.
- Update the diagram and output a port/variant verification report. Save only within authorized scope; do not discard unrelated edits or deploy.

Acceptance: both directions compile; existing functional output wiring is unchanged; switching to the already selected variant is harmless; a busy model or incompatible interface gives an explicit refusal.

## 5. Numerical and sequencing checks

Use exactly the same exported frozen problems and A14 initialization. First compare the full and no-iterate native solvers at cap 5 across all 10 records. Compare status and exact executed iteration count; compare returned X/U/pi/sl/su and first commands using a declared, justified tolerance. Save raw differences and build identities; do not declare equivalence from u0 alone. Investigate any failure instead of loosening tolerance post hoc.

Test actual S-function caps 1,3,5,10 and cap-port edge cases (finite rounding/clamping and nonfinite rejection); native checkCaps does not verify S-function ports. Verify reset clears history/state correctly and result/run IDs are unchanged. Run the armed PC target harness through the 200-trial schedule once per changed variant/interface and confirm 20 results per record, no duplicate/missing solve IDs, five iterations, and idle solver execution after completion.

Record residual-history availability and lengths without treating iteration-zero residual differences as a successful convention certificate. The independent 20-record original-log convention check remains paused.

Acceptance: full and no-iterate results agree within the predefined tolerance; functional and cap checks pass; failed cases retain evidence. Numerical equivalence is necessary but is not the Gate A hardware result.

## 6. Freeze timing evidence and usage

Build summary/manifest includes Variant, source/config/library hashes, port ordering/dimensions, store_iterates, tolerances, cap-patch version and compiler options. Add selected variant/build ID to each target application and acquisition/session manifest. Keep full and timing observations in separate identified series; never pool timings across instrumentations by default.

Before study acquisition confirm actual target task turnaround is collected and associated to solve IDs. Native timing capture has its own measured overhead; no_iterates is not an instrumentation-free benchmark. Recalibrate/validate capture after a relevant target-build change. Retain no-load-model and with-load zero-percent arms separately.

Acceptance: operator can identify the selected build from one summary and the recorded manifest, and can rebuild it through one documented entry point without hand edits to generated C.

## Commands to document after implementation

1. Open `scripts/s4/gate_a/run_build_gate_solver.m` and choose Variant.
2. Run that script from the project environment.
3. Inspect the build summary and port manifest.
4. Invoke the explicit model-switch helper with the same Variant.
5. Run the focused PC verification.
6. Generate/import/build the selected target application separately.

These commands/interfaces are proposed, not executable deliverables until implementation. The current PC batch command remains available and unchanged.

## Recovery and risks

Keep existing models/caches and raw recordings. On build failure leave its manifest failed/incomplete, never reusable as passed. If a MEX is locked, report the exact model/function rather than clear all MEX or close user models. If a numerical comparison fails, retain both builds and differences; do not deploy the no-iterate candidate. If target linking fails, inspect only that variant's dependency manifest and preserve known working applications.

Risks: conditional output-count errors, stale MEX/path selection, history retrieval left in generated code, differing initialization or numerical options, target/source package mismatch, incompatible legacy caches, and misleading labels claiming full assignment conformance. No new custom threads, live polling or numerical tuning are introduced.

## Discoveries

- The present builder hardcodes StoredIterates=true in metadata and store_iterates=true in solver options.
- The maintained S-function template already conditions seven full-history ports on store_iterates; first 27 default target outputs can remain stable.
- Disabling ControlDesk/Simulink logging does not disable internal iterate storage/extraction.
- Existing PC and target registrations must be explicitly tied to the selected variant; the ordinary controller registration cannot stand in for Gate sources.

## Decisions

Use `full_iterates` and `no_iterates` as public labels. One numerical factory, one build entry script, separate identities/caches. Maintain backward-compatible existing caller behavior while requiring an explicit variant in the new workflow. Preserve first 27 ports; do not move pi_all. Keep residual/QP statistics in the initial no-iterate version and disclose the remaining overhead. No deployment or timing-verdict claim from build success.

## Outcomes

Planning complete. Next implementation task: add the Variant option, cache signatures and the systematic build entry script, then generate/check both port manifests before changing the target model.

## Implementation evidence (2026-12-17)
Variant option, explicit identities/caches, build/MEX/registration entry point, manifests and safe model switching implemented. Both Windows interfaces built (34/27 outputs), generated extraction guard verified. All 10 final-iterate comparisons exact; actual S-function cap/clamp/round/nonfinite checks passed. Both 200-trial PC harnesses passed; reverse switches preserved ports 1..27. Cache hardening covers generated C/header inputs, settings and MEX hash. Linux dependency packages prepared; Linux target build/deployment and native timing remain unverified. Working target and legacy PC model were not automatically switched. Documentation: scripts/s4/gate_a/SOLVER_VARIANTS.md. Original-log convention check remains on hold.
