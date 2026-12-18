# Load calibration cal_01

All serial load MF4 trials were inspected. Raw files remain unchanged; CSV rows retain source paths and SHA256 hashes. Statistics use the last five seconds of common signal coverage. Valid trials require controller idle, constant actual K, no load errors, no counter gaps, no invalid turnaround samples, and no added overruns.

calibration_trials.csv contains every trial; calibration_table.csv selects one measured candidate for each nominal level. Nominal 100% targets 900 us of the 1 ms task period. Other nonzero targets are level percent times 1 ms. Zero is the measured K=0 overhead baseline, not zero turnaround. Filename labels are ignored in favor of recorded K.

The nine-level measured table is prepared. Candidates are not an exact-target certification: review target errors before freezing. Hardware fingerprint, timer resolution, cross-session reproducibility and final calibration freeze remain pending. No Gate A verdict.

| Nominal level (%) | K | Median (us) | Target (us) | Error (%) |
|---:|---:|---:|---:|---:|
| 0 | 0 | 0.818 | 0 |  |
| 1 | 2500 | 9.723 | 10 | -2.77 |
| 2 | 5100 | 18.577 | 20 | -7.12 |
| 5 | 13100 | 46.086 | 50 | -7.83 |
| 10 | 26400 | 92.553 | 100 | -7.45 |
| 25 | 66400 | 230.731 | 250 | -7.71 |
| 50 | 133000 | 464.928 | 500 | -7.01 |
| 75 | 200000 | 699.277 | 750 | -6.76 |
| 100 | 260000 | 907.726 | 900 | 0.86 |
