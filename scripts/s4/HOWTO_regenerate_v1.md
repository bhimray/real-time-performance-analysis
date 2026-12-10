# Regenerate Family 1 dataset v1

1. Check out the recorded source revision and configure the matching native tools.
2. Run startup_project. Generate the explicit S4 cohort via run_prepare_instances.
3. Collect the manifest and recording evidence in RECORDING_CONTRACT.md, including
   actual return trajectories and full-run plant/task channels. Keep original MATs.
4. Run run_prepare_dataset. Inspect Issues; do not enable execution with import errors.
5. Run run_studies with the frozen campaign reference profile and allowExecution=true
   only when ready. AllowBuild=false reuses matching solver caches; a mismatch stops.
   Per-trial artifacts resume only when the frozen record/config/build identities match.
6. Configure verified descriptor signal identities/supplement provenance, then assemble
   the dataset. Keep current plant/measurement state, plan-base job and age aligned.
7. Run v1_process, rate_fits and htf_analyze on the saved development dataset. Plot
   using run_plot_processing. Missing predictive values are not zero-filled.
8. A9.12 timing calibration uses distinct full-history F1 development samples at cap
   10 in the same machine/session as the times being normalized. Use calibrateTiming
   and normalizeTiming; never merge incompatible desktop/target timings.
9. After successful first-batch processing, run_expansion processes the declared A7
   rounds against available recordings for at most 24 machine-hours. Record shortages.
10. State sweeps and Gate A preparation are separate executable objectives and must
    not be triggered merely by plotting or summarizing existing data.

Data root: ecu.io.dataRoot()/S4/F1. Recording source MATs and existing S3b results are
not moved or rewritten. Derived artifacts overwrite only their own named files.
Store the datacard, actual cohort manifest, exclusions, model fits and settings with
the results. Statistical defaults require the assignment's confirmation/freeze process.
