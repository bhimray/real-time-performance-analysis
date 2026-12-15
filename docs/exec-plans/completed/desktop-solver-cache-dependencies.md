# Desktop solver cache dependency correction

## Purpose and scope

Preserve the existing five-state desktop solver and S3b/S4 numerical baseline.
No DEV/GAP correction: this changes cache eligibility only. An unrelated
`asm_speed_error.m` added to the model folder rejected a previously valid replay
cache even though its configuration and previously recorded sources matched.

## Plan and acceptance

1. Replace folder-wide source discovery with explicit OCP-generation dependencies.
2. Compare older v1 records against the required v2 dependency subset without
   rewriting `offline_build.mat`. Preserve configuration/environment equality.
3. Ignore only the uniquely delimited cache-loading section of `create_solver.m`
   when comparing its saved/current text. Keep initialization, profile options,
   numerical setup and build code protected. Reject missing/ambiguous markers.
4. Validate compatibility and rejection paths with synthetic tests and compare the
   existing replay record read-only. Do not build, load or execute any solver.

## Progress

- Implemented explicit dependency list; test-variant helpers apply to test profiles.
- Added `solver_settings_match` and `solver_generation_source`; cache failures now
  state the configuration, environment or generation-source mismatch.
- Five targeted MATLAB tests passed: legacy extra files/cache-loader edits accepted;
  changed generation code/configuration/environment, missing dependencies and
  malformed records rejected. No solver objects created.
- Existing replay cache matched the proposed current source list using its saved
  environment. Three changed/new helpers had no static issues; `create_solver`
  retained its two pre-existing static advisories, with no new ones.

## Discoveries

`vehicle_model` and `vehicle_rhs` generate the symbolic model; ASM adapters and
runtime plant helpers do not. Whole-folder enumeration conflated these roles.
The cache reader/settings recorder are cache policy, not generation dependencies.

## Decisions

- Keep the normal `setup_environment` and exact configuration/toolchain comparison.
- Do not rewrite old cache metadata to make it appear newly built.
- Preserve solver build options, compiled artifacts and runner `AllowBuild=false`.
- Keep `simulink_options` and the render compatibility helper conservatively
  tracked because the OCP setup/build calls them.
- Maintain the explicit source list when adding generation dependencies.

## Outcomes and limits

Metadata compatibility is verified; native solver loading/execution is deliberately
unverified. The read-only comparison reused the saved environment; it is not a
fresh full compiler/toolchain certification. Normal `create_solver` calls still
probe the current environment before comparison. No results were reproduced.

Next user action: rerun `run_s4_online_replay` with building disabled. A genuine
environment or generation change still requires a separately authorized rebuild.
Recovery: restore the touched source files from version control or the coordination
workspace backup; the native cache is not modified by this repair.
