# K=0 target commissioning: rec1_004

Source: `C:/Users/zxw240006/Documents/bxr240009/GateA_workload/Experiment_001/Measurement Data/rec1_004.mf4`.
SHA256: `UNRESOLVED: original filename is no longer present; do not substitute the similarly named logging-check file`.

This documents the previously inspected recording; no new acquisition or simulation was performed. The original filename was not found during this documentation update. Its current location and checksum need reconciliation; this audit retains prior verified findings only. This file is distinct from rec1_004_arm_1_session2_logging_check.mf4.

## Verified results

- 200 valid solves; unique increasing solve IDs; requested/returned IDs agree.
- 10 library records, 20 repetitions each; 200 unique record/repetition pairs.
- Commanded cap and actual SQP iterations are 5; status 2 throughout valid results. Status 2 is not a convergence certificate.
- Valid-result session ID is 2; initial pre-arm metadata may retain session 1.
- done=1, final busy=0, driver fault=0, failure_reason=0.
- Condition ID 1, requested/applied K=0, warm-up flag 0. This is WITH the load model present, not the absent-load condition.
- Previously missing phase, armed, busy, load_level_pct, load_model_present, expected_solve_count, load_init_status, load_step_status and buffer_bytes channels are present.
- Buffer bytes=67,108,864; initialization and step statuses zero.
- Controller task overrun delta=80; maximum recorded native turnaround=53.79546 ms. Load task overrun delta=0; maximum turnaround about 1.09855 us.

## Interpretation and remaining evidence

K=0 functional replay and expanded recorder coverage are verified. Native turnaround/result association was established for rec1_003 (next sample with one-call counter increment); do not claim that association was independently verified here. Channel presence alone does not certify every contract binding or immutable build provenance.

Hardware/LLC/core assignments, exact deployed binary/source/library hashes, recorder settings, overhead and timer resolution need a saved manifest. This recording is not an idle calibration trial, a 100%-load test, an absent-load test, a session warm-up or a completed S6 study. No Gate A verdict or original-log convention pass is claimed.
