# Selected hard-sample timeout experiment

## Authorized scope and order
1. Reuse the existing test_timeout variant/factory, saved cap studies, selected
   records, replay initialization, solve/capture and progress/report helpers.
2. Rank actual cap-200 status-0/2 problems needing more than ten iterations.
   Default one hardest per recording/start, configurable to all eligible.
3. Validate actual solver options, run each chosen frozen problem once only when
   explicitly enabled, retain native/wall timing and returned-plan usability.
4. Wire check 02, central recording-based overwrite paths, progress and summary.
5. Validate synthetic selection, option checks, usability, timing/verdict and the
   disabled-execution guard; statically check changed files only.

## Boundaries and decisions
No build, solver invocation, actual analysis or scientific results generation in
this implementation task. Controller, normal/reference settings and S3b equations
stay unchanged. Existing 2 ms ZERO variant is separate from normal solver cache.
Actual timeout status 7 is required for new evidence to pass timeout coverage;
convergence/cap/failure before timeout remains unverified. Record both timing
sources and overruns; solver timeout is checked at checkpoints, not a hard deadline.
A6 candidate usability here is a desktop returned-plan assessment, not an observed
target wrapper/hold trace. Failure-hook tests remain a separate objective.
Missing hard/source/build evidence is reported, never regenerated implicitly.

## Progress and validation
Implemented and validated using synthetic in-memory fixtures: measured hard-case
ranking/limits and saved-input errors; actual-option rejection; finite/bounded
candidate and failure-status decisions; wall/native overrun calculations; timeout
coverage/verdict consistency; and the disabled-execution guard. All eight changed
MATLAB files passed checkcode with zero findings. No solver was created, built or
called; no recording-derived data or analysis results were produced.

Real timeout observations remain pending the user's run and a matching separately
built test_timeout cache. Target wrapper/hold verification remains separate.
