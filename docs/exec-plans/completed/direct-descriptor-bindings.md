# Direct-recording descriptor extraction

## Purpose and baseline

Implement the user-approved channel, measured-speed and scene-metadata bindings.
Preserve five-state N40 physical-input baseline, DEV-03/04 and existing activity
definitions, solver settings/calculations and saved scientific artifacts.

## Plan and progress

1. Verify raw/readable native channel paths and actor timing convention: completed.
2. Add direct layout resolution without replacing custom/legacy identities: completed.
3. Reuse recorded traffic speeds; verify active actor order and Ts position offset:
   completed, with separate provenance outside the numeric predictors.
4. Recheck recording-specific instance/acquisition metadata; use commanded signed
   acceleration only with applicable profile-phase evidence: completed.
5. Restore same-run previous usable history, direct residuals and returned activity:
   completed. Prediction-error norm remains explicitly unavailable.
6. Targeted validation and documentation: completed. No solver or batch regeneration.

## Discoveries

The raw/readable files preserve planUsable, job ticks and all Fellow channels.
Old descriptor bindings referenced command_hold/launch_tick_function; actual direct
records use result_handling/run_control. Frozen obstacle station is Ts ahead of
the measured traffic station. The lab horizon orders two active slots ascending.
The registry's ten acquisition attempts match lab campaign definitions/readbacks.

Native acquisition elapsed time need not equal ASM progression under overruns.
A blind nominal braking-end cutoff could therefore assign zero too early. The
verified initial-speed -> constant-braking -> stopped profile is qualified using
recorded speed; the acceleration magnitude stays commanded metadata. Ambiguous
boundaries remain unknown. No measured derivative is estimated.

## Decisions

Exact timestamp/run/job verification; no clock rounding, nearest actor matching,
unshifting or guess substitution. Legacy bindings remain default for legacy files;
only the unchanged default map auto-resolves on direct provenance. Explicit custom
maps are respected. Numeric predictor columns are unchanged; SceneProvenance and
SceneMetadata carry the source/method evidence. Original files stay protected.

## Outcomes and limits

Fourteen targeted MATLAB tests passed. Thirteen changed MATLAB files had zero
Code Analyzer issues. Read-only in-memory checks of five selected launches from
one warm and one cold file had 5/5 scene-complete, 5/5 earlier usable-job matches
and 5/5 returned-activity rows each. The only missing history feature there was
prediction_error_norm; that norm's A9.10 base/age association is not implemented.
These checks do not certify every recording/future cohort or calibration readiness.

No solver build/solve, real descriptor batch, saved dataset/table generation or
scientific output overwrite was performed. Next explicit user runs are
run_s4_descriptors and run_s4_assemble_dataset; labels/references need no rerun for
this extraction-only change. Restore scoped source/docs from coordination backups
or version control to undo; raw data and all saved results are untouched.
