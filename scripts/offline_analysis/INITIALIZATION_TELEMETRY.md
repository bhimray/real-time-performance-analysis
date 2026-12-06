# Incoming solver initialization telemetry: SCALEXIO handoff

## What changed

The project-owned S-function generation template appends five **output-only** vectors. Existing outputs 1–16 and all ten existing input connections retain their positions. `pi_init`, `slacks_init`, reset and other initialization settings are unchanged. The built-in `pi_all` output remains disabled; a separate appended `pi_after_solve` port preserves the existing port ordering.

The incoming vectors are copied after all input initialization and iteration-cap settings, immediately before the current single SQP solve. The returned pi is copied after that solve returns. There are no new `ocp_nlp_set*` calls, reset calls, delays, feedback connections or changes to warm-start logic. The C getters only read the NLP output structure and copy into Simulink output buffers. Widths are checked against runtime solver dimensions before copying.

Current five-state, N=40 port map (Simulink one-based output numbering):

| Port | Name to use in telemetry | Width | Stage-major layout |
|---|---|---:|---|
| 17 | `pi_before_solve` | 200 | 5 values per transition, stages 0..39 |
| 18 | `lam_before_solve` | 1050 | stage 0: 36; stages 1..39: 26 each; terminal: 0 |
| 19 | `sl_before_solve` | 200 | 5 lower slacks per stage, stages 0..39 |
| 20 | `su_before_solve` | 200 | 5 upper slacks per stage, stages 0..39 |
| 21 | `pi_after_solve` | 200 | 5 values per transition, stages 0..39 |

These numbers apply to the current enabled native outputs. After regeneration, verify the actual generated source/MEX has 21 outputs before wiring. Do not enable additional native output flags without checking numbering again.

## What you do next

1. **Check the build machine paths.** On the machine inspected, `config/local.json` still points to `C:/Users/bxr240009/...`. The project-bundled CMake path expected by `build_scalexio.m` is missing; an installed CMake is available at `C:/Program Files/CMake/bin/cmake.exe`. The configured CFD 26.1 cross-compiler executable was also not found here. Configure valid acados/CasADi/CMake/target-toolchain paths on your actual build machine. No local configuration/toolchain paths were rewritten by this change.
2. Stop simulations and close the compiled controller model, saving your edits. Open the intended MATLAB project. Regenerate and rebuild the acados SCALEXIO sources and its host MEX using your existing `build_scalexio` workflow. Rebuilding only the Simulink model does not render the changed templates.

   ```matlab
   root = currentProject().RootFolder;
   addpath(fullfile(root,'src'),fullfile(root,'config'),fullfile(root,'scripts','build'));
   result = build_scalexio(Root=root, Jobs=4);
   which acados_solver_sfunction_ecu_vehicle_nmpc -all
   ```

   The resolved S-function must be the new `buildSCALEXIO/c_generated_code` MEX. Do not manually run the target-generated `make_sfun.m` to compile against Linux libraries; `build_scalexio` already compiles the host MEX against its separate Windows libraries.
3. Reopen your actual Task 2 NMPC Simulink model. Refresh/compile its S-function block. It must expose **21 outputs**. Keep all old input/output wires unchanged. Refresh the mask port labels if the old block still displays only the original labels.
4. Connect outputs 17–21 **only to telemetry/logging sinks**. Follow your existing `slack_values` / `lam_stage0` unwrapping pattern, using the five names above under `telemetry_unwrapped`. Keep each signal a flat vector of the stated width. The readable converter expects original recorder paths ending in `/telemetry_unwrapped/<name>` and elements named `Out1[0]`, `Out1[1]`, etc., matching the existing unwrapped-vector convention.
5. Save the model and rebuild your SCALEXIO SIC/application using the existing project/ConfigurationDesk workflow. Deploy the newly built application. Refresh the ControlDesk variable description so the new variables are available.
6. In ControlDesk, record **all elements of all five vectors**, on **Periodic Task 2**, downsampling **1**. This adds 1850 scalar values per completed recorded solve. Keep x_init/u_init, x0, parameter trajectories, bounds, solver status, SQP/history signals, Task Call Counter and Overrun Count in the same recording. Do not sample these initialization vectors from the plant raster or independently shift them.
7. Run a short capture first. Check widths, common raster/time base and presence through a nonzero/long solve. Incoming pi can be zero at startup; subsequent values need not be zero. Capture during failures as well. Keep invocation identity via the recorded Task 2 counters and native sample times.
8. Export the new raw MAT and run the existing readable conversion. The converter now adds `record.initialization`, preserving incoming arrays separately from `PiAfter`. The offline importer constructs `InitialIterate` from the actual incoming snapshots; it does not substitute returned values. Missing any of the five recorded vectors produces an explicit completeness error. Old recordings without these vectors remain supported and are still marked as missing initialization.

## Validation and interpretation

Desktop tests compile baseline and instrumented S-functions, compare non-timing outputs and check pre/post carry-over. A separate synthetic-channel test checks all 1850 values, exact clocks, stage-major decoding and old-record compatibility. These tests do not constitute a Linux target build or hardware validation. The user-owned controller model and target application have not been edited, rebuilt or deployed here.

Snapshot copying and recording add work around the solver. That can increase runnable/task turnaround even though initialization and optimization behavior are unchanged. The incoming copies occur before the internal solver timer; returned pi copying occurs after it. Measure target timing again after instrumentation.

This captures the NLP initialization, not QP-internal memory. Keep solver option/version/build provenance with the capture. The current template/test covers the project's single-call SQP path; RTI/custom-update multi-solve variants need separate instrumentation validation.

## Changed files

* `dependencies/acados_v054_compat/templates/matlab_templates/acados_solver_sfun.in.c`: appended port dimensions and read-only pre/post getters.
* `dependencies/acados_v054_compat/templates/matlab_templates/make_sfun.in.m`: matching port labels.
* `src/+ecu/+scalexio_analysis/describe_channel.m`: readable snapshot channel names.
* `src/+ecu/+scalexio_analysis/read_initialization_snapshots.m`: ordered snapshot extraction with clock checks.
* `src/+ecu/+scalexio_analysis/decode_recorded_arrays.m`: exposes snapshots in readable records.
* `src/+ecu/+offline_analysis/import_scalexio.m`: restores captured incoming arrays for future offline replay.
