# Saved-data S4 processing

| Runner | Role |
| --- | --- |
| v1_process.m | Label/status summaries, paired counts and observed outcome rates |
| rate_fits.m | Warm valid-tail rates, R², exclusions and first-step ratios |
| htf_analyze.m | H-T and H-F statistical fits; no solver |
| run_calibrate_timing.m | Explicit cap-10 native solver calibration; opt-in execution |
| run_normalize_timing.m | Saved native time and same-session reference -> normalized timing |

dataset_v1.mat is authoritative and retains recording keys. Standard labels.csv
uses the fixed A8 schema; labels_row_identity.csv preserves the recording identity
for each export row. Do not join repeated trajectories on instance/k alone.
For figure generation use ../plotting/run_plot_processing.m. See ../README.md.
