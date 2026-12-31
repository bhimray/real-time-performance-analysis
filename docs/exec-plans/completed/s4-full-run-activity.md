# Full-run activity and Figure 4

## Purpose and scope
Compute A9.8 row states for every genuine returned solve in Running, then plot
recorded nlp_iter over native time for five matched F1 warm/cold pairs. No solver,
raw input, descriptor or controller changes. Retain DEV-01/DEV-04 five-state,
stage-0 through N-1 baseline; no terminal-row coverage is claimed.

## Progress
- Implemented keyed transition counter, per-recording evaluator, batch saver and plot.
- Verified four synthetic tests, clean checkcode on all six new MATLAB files, and the real ten-run artifact.

## Decisions
Use returned X/U and slacks only, exact job/run/native-time identity and the archived
config. First comparisons and missing evidence are NaN. Compare consecutive returned
jobs, not last-usable history; job ticks need not differ by one. Plot elapsed native
snapshot time, without inventing a measured hardware launch/completion timestamp.
Default instances 1:5 are deterministic and can be overridden with five explicit IDs.

## Discoveries
Existing history descriptors summarize preceding usable jobs only at selected launches.
The directSampleMap supplies all genuine returned jobs within Running. Reuse existing
recordedActivityRows and reference_metadata classification without numerical changes.

## Checks and recovery
Run tests/s4/testIterationActivity.m, checkcode on new files, and serially compute the
ten recordings. Inspect coverage/reasons and export a hidden review plot. Outputs live
only under data/S4/F1/processing/activity_timeline*. Raw recordings remain read-only.

## Outcomes
2026-12-29: computed instances 1:5, warm and cold, with 1,120 returned solves,
all having verified activity; 1,110 consecutive comparisons and 424 solves with
changes. The ten first solves are deliberately not compared. All group totals
reconcile. Four focused tests passed, all six new MATLAB files passed checkcode,
and a hidden real-data plot was rendered and visually reviewed. Derived output:
data/S4/F1/processing/activity_timeline.mat and its Runs/Summary CSVs. The review
PNG is temporary; plot_iteration_activity reads the saved artifact without
recomputation. No original recordings, descriptors or solver settings were edited.
Full runs means returned jobs during Running, not internal SQP iterates, Stopping,
or hardware invocation timing. Known retained DEV-04 stage scope remains explicit.


## Figure simplification, 2026-12-29
User requested an overlay instead of lower activity strips. Replace the four-row
strips and dot overlays with one narrow top band inside each SQP axes, coloured by
total changed rows. White is zero; grey is unavailable. Use shared axis labels,
short titles and a shared scale. Group-specific counts remain in the artifact;
classification, comparison data and native time conventions do not change.
