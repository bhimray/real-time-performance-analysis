PROFILER PIPELINE

Project files:
scripts/run_decode_scalexio_profiler.m
scripts/run_plot_scalexio_profiler.m
src/+ecu/+profiler_analysis/decode.m
src/+ecu/+profiler_analysis/reconstruct_executions.m
src/+ecu/+profiler_analysis/plot_results.m
src/+ecu/+profiler_analysis/compare_recording.m

Run the decode runner, then the plot runner. Decoder outputs go beside the
original profile in a NEW *_decoded folder; reruns use a unique suffix.
The plot runner uses profile/outputFolder from the decode runner, or loads
the default decoded folder in a fresh session. Set them explicitly for other runs.

Optional MAT cross-check after decoding:
comparison=ecu.profiler_analysis.compare_recording(profile, ...
    fullfile(projectRoot,'results','SCALEXIO','rec1_012.mat'),outputFolder);

Outputs:
profiler_readable.mat: every raw field/tick/payload and derived tables.
task_executions.csv: candidate starts, endpoint pairs, elapsed spans/status.
unmatched_end_events.csv: all candidate ends without accepted exact pairing.
overrun_events.csv: raw code-23 events with original record indices.
event_dictionary.csv: provisional meanings, evidence, native-validation flag.
stream_summary.csv: per-stream counts and observed paired-span statistics.
decoding_summary.csv: sequence continuity, file-order reversals, pairing counts.
VALIDATION_STATUS.txt: interpretation limits.
figures/: separate timeline, duration, overrun and quality PNG/FIG files.
mat_comparison.csv/.mat: optional peak matching and estimated clock offset.

The original binary is not modified. No MAT offset is applied to saved times.
TickSeconds defaults to 1e-9 based on periodic spacing and matched MAT peaks;
it is configurable. The 44-byte little-endian layout is observed, not a vendor
file-format specification. HeaderWord remains unknown. Stream/source/CPU fields
retain numeric identities; no unverified Platform/task names are assigned.
Code 20 is deliberately an activation candidate: the older installed header
calls it registration, but its repetition here requires native validation.

Pairing accepts only a unique exact EndTick -> code-22 StartTick within the
same stream/source/CPU. It does not guess missing starts or sum nested spans.
Elapsed_s is NaN for unpaired/ambiguous starts. Raw span endpoints remain intact.
Unmatched events do NOT automatically prove capture loss. Sequence continuity
does NOT prove no events were lost before file writing. Elapsed time is not
established CPU time. An observed maximum is not a proven WCET.

NATIVE VALIDATION CHECKLIST (still pending):
1. Open the original capture in the compatible dSPACE Profiler installation.
2. Confirm timestamp scale, fields, task identities and event definitions.
3. Inspect five long controller spans and corresponding overrun event groups.
4. Inspect unmatched endpoints and stream boundaries; explain partial coverage.
5. Confirm whether spans include preemption and how profiling affects runtime.
6. Record validation evidence before marking any NativeValidated flag true.

MAT comparison matches sequences of durations above 50 ms (a matching heuristic,
not an asserted deadline) and requires maximum discrepancy below 1 ms.
The estimated offset is comparison metadata, not a synchronization guarantee.
