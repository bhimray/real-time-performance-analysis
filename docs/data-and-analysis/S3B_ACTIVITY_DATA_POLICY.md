# Temporary S3b activity-data decision

Decision date: 2026-12-07. Owner: project user. Status: accepted temporary method;
implemented in descriptor activity on 2026-12-07 under explicit user instruction.

## Current decision
For the current reporting work, use recorded X/U initialization guesses as an
activity proxy where actual returned trajectories are unavailable. Reuse the
existing geometry/activity definitions. Keep the actual incoming arrays intact.
Do not claim exact reconstruction of a returned plan or silently reverse shifts,
replace dropped stages, interpolate missing jobs or invent missing values.

Warm-start guesses can contain shifted previous returned plans; cold-start guesses
can instead be canonical initializations. Record which source, native sample/job
identity and recorded shift were used. Retain the previous-usable-job association
from full recording history; a previous selected sample is not a replacement.
This temporary choice does not change usability, solver settings or constraints.

Slacks must have explicit provenance: Out19/20 are before-solve lower/upper slacks;
telemetry_unwrapped/slack_values contains returned slacks. State which slack source
is used with the proxy. Do not silently describe incoming/returned mixtures as a
single actual solver iterate. Unknown activity remains unknown where the accepted
proxy still cannot provide the required inputs.

## Future-agent action when new recordings arrive
During relevant data-preparation, logging or descriptor work, inspect the new
recording's channel metadata for actual returned X/U trajectories, returned
slacks, job/sample identities and timestamps. Do not repeatedly scan unrelated
files or start a solver merely to detect channel availability.

Verify that the candidate channels are outputs after solve, not shifted guesses;
check dimensions, stage ordering, complete coverage and correspondence to the
frozen problem. Names such as x_pred alone are insufficient proof.

When suitable returned-plan data are verified, STOP before changing the activity
source. Ask the user for approval, citing this document, and explain:
- which new recording/channels supply actual outputs;
- which descriptor/activity-history calculations would switch sources;
- which existing derived outputs would need regeneration.

Only after approval, replace the temporary proxy for the applicable recordings,
reuse the existing numerical helpers, and check only affected code/dependencies.
Do not automatically rerun studies, regenerate data, alter raw recordings or
rewrite past results. Respect the recording-based overwrite policy for any
separately authorized regeneration.

## Implementation and provenance
recordedActivityRows now evaluates the earlier usable job's own recorded X/U
initialization (WarmX/WarmU: names are historical) against that same job's frozen
parameters/bounds and InitialIterate.sl/su before-solve snapshots. It preserves
all input entries, including node zero, and never combines those guesses with
returned slacks or attempts to undo shifts. These are initialization-activity
proxies, including canonical cold guesses, not certified returned-solution activity.
The existing reference_metadata row classifications and scales are reused.

historyDescriptorTable uses this same proxy for both sides of an activity-change
comparison. Last-usable identification, real iterations/residuals/cap flags and
past-only full-history matching are unchanged. Missing initialization remains
unavailable rather than silently falling back to returned slacks or guesses from
another record. Missing/nonfinite row entries remain unknown.

Saved descriptor tables retain activity_source, activity_slack_source,
activity_job_tick, activity_recorded_shift_steps and returned_activity_data_available,
alongside last_usable_record_index/time. The shift is recorded, not applied or
inferred. None of these provenance columns enter DS0/DS1/DS2 predictors.

returned_activity_data_available only detects candidate future output coverage;
it does NOT switch the calculation. Future agents must still verify source/stage
semantics and ask for the approval described above before replacing this proxy.
Only small synthetic validation is authorized for this implementation; no solver,
real descriptor batch or scientific result regeneration is part of this task.
