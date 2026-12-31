# Family 1 lab automation bridge

## Scope and branch
2026-12-31 user requested comparing scalexio_model_lab and importing/updating
acquisition automation on feature/ocp-six-state-normalized-inputs. Lab reference:
origin/scalexio_model_lab at aa2445d0. User explicitly requests 20 training and
30 calibration instances (IDs1:20,151:180), not the S4 first-batch20+10 cohort.
Keep original first-batch and current-maneuver runners unchanged.

## Plan and decisions
Reuse the existing finite instance-driven Python campaign runner. Import only
changed lab ControlDesk/waiting adapters, not hardcoded paths, MATLAB repeat-only
batches, pyc caches or unrelated models. Add explicit20+30 campaign preparation
and a preview-default runner with six-state build/port preflight. Existing scenario
definitions are reused; newly requested IDs use archived scenario settings. Save
only a separately named campaign folder. No COM/HTTP/target calls in validation.

## Progress
Imported two adapters; added MATLAB campaign exporter and Python scoped entry.
29 Python tests, four MATLAB tests and the full100-job preview passed.

## Discoveries
Generic Python entry matches lab branch; repeat-only MATLAB scripts do not select
instance IDs. No local lab profile exists here. No buildSCALEXIO/build_manifest.json exists in this checkout; a new target build
and six-state model commissioning are required before live execution.

## Verification
Run MATLAB cohort/export tests and Python fake campaign tests. Export requested
100 jobs and preview with example profile. Report configuration/build blockers;
do not launch/reload/download an application, nor overwrite raw recordings.

## Outcomes
2026-12-31: prepared100 jobs (20 training IDs1:20 and30 calibration IDs151:180,
warm/cold each). Existing definitions/source library retained;20 additional
calibration instances generated explicitly with archived settings. New campaign
has a named acquisition subfolder to prevent old/new recording collisions.
29 Python tests and four MATLAB exporter tests passed. MATLAB checkcode on three
changed functions was clean. Full preview validated100 jobs with zero device calls.
Live blockers: no local build manifest, no local lab profile, incomplete verified
scene mappings and six-state port commissioning. No COM/HTTP/target calls, solver
builds, application reloads or live recordings were performed. Original generic
entry and old first_batch definitions remain unchanged.

