# Shared S3b selected records

## Purpose and plan
2026-12-07 user direction: retain every recorded status 2/4 and ten obstacle-related
status-0 samples per recording. Save frozen inputs once and use them throughout
applicable S3b studies. No solver, scientific analysis or plotting is authorized.
Preserve the current five-state baseline and all DEV/GAP numerical decisions.
1. Reuse canonical import, existing status selection pattern, constraint geometry,
   and local seeded RNG. Separate obstacle evidence, selection, persistence/loading.
2. Save full frozen selected problems, indices/times/reasons/configuration and
   native job/Task-2 clock context with a per-recording report.
3. Replace full-sample study imports with saved selections; guard existing saved
   evidence by source IDs. Keep plant checks on full runs and injection tests separate.
4. Run focused synthetic preservation/selection/loader checks and static analysis.
5. Prepare real selections only; no solver construction, replay or result production.

## Progress
Implementation applied. Static checks found zero syntax errors. Focused synthetic
checks passed for status retention, ten-success selection, obstacle eligibility,
seed reproducibility, frozen-input preservation, shortages and input restriction.
User subsequently restricted this task to code and small validation. The staging
preparation tool request was terminated; a filesystem check found zero staged
selected-record MAT files. No selection files were copied into the project.
The user will generate the selected data and authorize later analysis.

## Decisions
Use recorded ellipse longitudinal overlap along the prediction horizon as the
explicit encounter criterion. Actual returned trajectories provide activity when
available. Never treat incoming guesses as returned output. Prefer active success
samples and spread selections over time using a stored seed. Save shortages.
Study-script adapters must not silently use all samples when a selection is absent.
Aggregate evidence needs original RecordIndices; do not invent sample mappings.
No extra cohort label is added.

## Discoveries
The old selector requires four families; the existing VEOS event replay selects
status 2/4 but also solves. Reuse its predicate rather than invoke replay during
preparation. The canonical importer already preserves frozen inputs and indices.

## Outcomes
Code and focused validation complete; actual selection generation and saved-file
round-trip validation are deferred to the user. Preserve raw/readable sources;
overwrite only each recording's selection MAT/report. Recover code changes from
the scoped pre-edit backup; never reset the untracked S3b folder.
