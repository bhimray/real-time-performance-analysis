# Figure 2: required iterations versus situation

## Purpose and scope
Implement four pooled-record comparisons (speed, normalized obstacle distance,
current returned noninactive row count, scaled prediction error) with separate
warm/cold medians. Preserve raw/dataset/descriptor/trial artifacts and all solver
settings. Retain DEV-01/DEV-04 five-state/stages 0:N-1 scope. No solver calls.

## Progress
- Verified dataset identity and archived trial schema through MATLAB MCP.
- Implemented and verified archived activity extraction, tie-safe medians, panel filtering and modular plot.

## Discoveries
Dataset has 694 warm/644 cold exact labels. current_noninactive_count is absent.
Trials in S4/F1/studies/<recording>/<profile>/sample_<k>/trial.mat hold both Online
solutions, including final X/U/slacks and stored iterates. Prediction error has
378 warm/328 cold finite exact rows; other panels must not inherit that exclusion.

## Decisions
Use current returned Online X/U/slacks with existing reference_metadata classifier,
not reference solution/previous-usable counts. Validate trial and label identities.
Compute continuous medians over 21 sorted records, expanding boundary ties; use
A9.1 ceil(0.5*n) order statistic. Discrete X uses all records at each distinct count.
Save plotted record identities, actual window bounds/counts and coverage by panel.
Preparation reads trials once; plotting reads the derived artifact only.

## Verification and recovery
Synthetic checks: missing features excluded per panel, no cross-start smoothing,
window tie-order independence, integer row counts, explicit missing trial evidence.
Verify real coverage and render four panels. Derived output only under
S4/F1/processing/situation_iterations*. Record failures rather than substitute history.

## Outcomes
2026-12-29: completed serial preparation over 822 archived problem identities.
Current-return activity covers all 1,338 exact labels (694 warm, 644 cold), with
no activity gaps. Speed, distance and activity panels each use 694/644 records;
prediction error uses 378/328, excluding 316 missing features per start. Every
panel/start includes all 30 development instances. Preparation saved
S4/F1/processing/situation_iterations_development.mat plus PlottedRows, Medians,
Coverage and ActivityEvidence CSVs. Raw/trial/dataset/descriptor files unchanged.
Four synthetic tests passed; all six new MATLAB files passed checkcode. Real
coverage and plotted-identity uniqueness were checked. Rendered four panels were
visually reviewed after replacing an unsupported math-text Y label with plain
text. Plotting does not reread trials. Existing legacy overview plotting remains
unchanged; new Figure 2 entry point is plot_situation_iterations.

