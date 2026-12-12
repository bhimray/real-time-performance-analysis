# Observed one-family S3b certificate and campaign

## Authorized scope and baseline
User directs reporting whatever results exist for the current one-family study.
Generate certificate/campaign from saved evidence only; no solve, simulation,
refinement, replay, correction of failed checks or study rerun. Preserve five-state,
N40 physical-input baseline/deviations and label ASM check 11 as conversion.
A10/A12 source identity is current reporting provenance, not an invented original
recording/build fingerprint. No freeze or full four-family conformity is declared.

## Plan
1. Load selected cohort metadata and saved objective reports with stable file hashes.
2. Aggregate all starts/recordings/subchecks; preserve observed outcomes separately
   from provenance/coverage verification and show measured numbers/evidence links.
3. Assemble campaign known values from saved config/selection/check metadata. Mark
   every unestablished field unknown; record actual failures and missing checks.
4. Wire both reporting entry points and validate small synthetic reporting cases.
5. Generate the real text report bundle only, using permission-respecting staging
   and publication to the central recording-named reporting folder.

## Progress
Implemented, validated and published the requested observational report bundle on 2026-12-08.

## Discoveries and decisions
Previous entry points were manual-input templates. Original writers could not
aggregate per-record/start outputs. Several passed reports lack historical build
identity. Check 10 has no established variant choice and 12a reports failures; no
missing report is interpreted as passing. Reporting is permitted despite these
outcomes, because the artifact records limitations rather than certifying a freeze.
Source hashes do not invalidate/rebuild caches and are not solver-cache keys.

## Validation and outcomes
Synthetic reporting validation passed for multiple starts, preserved observed passes,
synthetic/missing provenance, missing subchecks, failure precedence, measured-summary
rendering, invalid configuration rejection and explicit non-frozen campaign state.
The certificate observation-list orientation issue found in that test was corrected;
UTF-8 source I/O was used for the correction. All eight changed MATLAB files have
zero remaining static-analysis findings.

Real reporting assembled 40 existing objective JSONs and the persisted F1 cohort:
10 recordings, 115 selected records. No numerical check, simulation, solver creation,
build, replay or refinement was run. No original study report or recording changed.

Published and independently verified seven UTF-8 artifacts under:
data/S3b/analysis/reporting/rec1_030_warm_to_rec1_048_cold_10_recordings/
- instrument_certificate.md and instrument_certificate.json
- campaign_v1.json and campaign_sheet_v1.md
- campaign_validation.json, saved_reports_snapshot.json and fingerprint.json

Publication checked exact report inventory and all source-report hashes again.
JSON schemas parsed, 13 certificate rows were present, the 12a failure was retained,
and campaign FreezeState=not_frozen / FullAssignmentPilot=false were verified.
Report artifacts were assembled in memory and staged in the coordination workspace;
final writes used the explicitly escalated filesystem path, not MATLAB to bypass
the chat's writable roots. Both run scripts now load saved evidence automatically.

Source edits have scoped original-byte backups/concurrency checks. Output
publication overwrites only this report bundle. All original study data is preserved.
Next action after this task is user review of the observations, not an automatic study.
