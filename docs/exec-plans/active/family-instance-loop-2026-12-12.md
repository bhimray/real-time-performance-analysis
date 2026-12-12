# Sequential family-instance loop

Objective: reuse the verified isolated acquisition function sequentially. Preserve
the five-state/N40 numerical baseline, source instance values/seeds, cohort labels,
25m ModelDesk origin and MF4-only output. No new in-run health polling or target restart.

Implementation: callable run_job with explicit copied job/profile, outer campaign
lock, dynamic cohort/mode/repetition selection, whole-selection preflight, unused
attempt allocation, atomic batch journal, verified-artifact resume, fail-fast.
Family1 mapping only; unsupported families rejected before device calls.
Whole-family JSON exported from existing 30-instance library without regeneration.
Training=20; calibration=10; no evaluation relabelling. Warm default; both modes
require verified controller start-mode mapping (fixed warm is insufficient for cold).

Validation: synthetic single-run and multi-job ordering/failure/resume tests; full-family
preview. No live batch, scene download or target lifecycle commands authorized by
implementation checks. Next commissioning: two explicitly selected native instances,
verify MF4 plus post-capture reset and measurement-stop, then full family.

Evidence: MATLAB MCP R2024b verified; existing library exported with 30 instances /60 definitions, no regeneration or device calls. Full-family warm preview shows30 jobs (20training,10calibration), no commissioning declarations missing. 22 targeted synthetic tests passed before final setup-failure guard; check final test result for that guard. Source data and numeric baseline preserved. No native acquisition or target command issued.

Final checks:23 targeted synthetic tests pass, covering callable single-run compatibility, selection/order, full-selection preflight, failure/resume, file integrity and parameter isolation. Full Family1 warm preview:30jobs (20training,10calibration), zero commissioning declarations missing. No native two-instance pilot or batch has been executed.

2026-12-12: Added --order by-mode (warm group then cold group), distinct batch folder and existing ordered-job hash recovery protection. Added mode readback after download/reset and before recording, with manifest mode_evidence. Read-only MATLAB inspection: loaded model clean, isWarmStart Value=1 connects to warm_start. Internal cold solver memory behavior remains to be validated against deployed build; no model changes or live acquisition.
