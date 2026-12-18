# Gate A zero-load commissioning audit: rec1_003

Source: `C:/Users/zxw240006/Documents/bxr240009/GateA_workload/Experiment_001/Measurement Data/rec1_003.mf4`.
SHA256: `595bfc54eeac1d4318b93d9670e59a61c824d4d5ca409ab03627b37ae3980f07`.
Raw file was read only and retained at its original location. This report does not claim a complete Gate A session or verified binary fingerprint.

## Functional replay checks

- 200 result_valid samples, solve IDs exactly 1..200, requested and returned solve IDs agree.
- 10 records, 20 repeats each, 200 unique record/repetition pairs.
- Actual SQP iterations = commanded cap = 5 for all 200; status = 2 for all.
- completed_solve_count reaches 200; done=1 at MF4 time 26.350504 s; driver fault and failure reason stay zero.
- Condition=1 during acquisition, session=1, warmup_active=0; requested and applied cache-line count K=0 throughout.
- Each record's returned u0 is exactly identical across its 20 repeats.

## Timing and capture

Controller group: 474 samples over 0..27.600527 s. Task call counter increases by 552; overrun count increases by 79. Do not infer missing solver results from the overrun count: all 200 valid results are present.

The task-turnaround channel sampled alongside a result is too small to represent that solve (all 200 below its solver time). The NEXT recorded turnaround is consistent with that solve for all 200 cases; corresponding task-call counter increment is exactly 1 in every association. Median next-sample task turnaround = 47.123328 ms; maximum = 53.815465 ms. Mean absolute difference from solver time = 0.028978 ms. This is an observed association for THIS build/capture; retain both raw samples/counters and reverify after relevant build/capture changes rather than shifting arbitrary records blindly.

Solver-time 5th/50th/95th percentiles = 38.88795/47.0945/53.4072 ms. 78 solver times exceed 50 ms; task overhead can also push total turnaround over the period. Current controller task has 79 overruns. No overruns were treated as an automatic abort or silently removed.

Load task: 27,602 samples, task-counter delta 27,601, zero overrun increase. Median turnaround = 0.786733 microseconds; maximum = 1.433663 microseconds. This is K=0 evidence, not a calibrated nonzero load level.

## Recorder gaps to fix

These contract signals were not found: phase, armed, busy, load_level_pct, load_model_present, expected_solve_count, load_init_status, load_step_status and buffer_bytes. Add the real corresponding channels to the recorder and verify samples. Build/library/session provenance and recorder settings still need a saved manifest. Measuring a signal in a layout does not prove it is selected for recording.

## Outcome and next action

Functional 200-trial target replay succeeded. Timing is available, with an explicitly observed one-invocation turnaround association. Logging is not yet complete and the 50 ms controller task overran. No full-study verdict, capture-overhead calibration, nonzero-load calibration or three-arm comparison is established. Next: add missing channels, retain/report the overruns and agree the replay-period policy before freezing study acquisition; then calibrate load levels with controller idle. Do not change overrun settings or discard samples automatically.
