# New Gate A MAT-export audit

## Purpose and scope
Inspect data/Gate_A and compare available calibration/dry-run evidence with S4/A14.
No target acquisition, branch checkout, solver build, new solves or raw-file edits.
Preserve the selected F1 five-state/N40 baseline; no DEV/GAP correction is authorized.
User explicitly defers the no-load-model result. Keep it absent, never K=0-equivalent.

## Progress
- MATLAB MCP connected; read S4, A12-A14 and lab-branch signal/driver contracts.
- Found 13 raw ControlDesk MAT exports, 8123 channels in the 100% dry-run capture.
- Read-only inspected origin/scalexio_model_lab at 66acf18e (2026-12-18).
- Branch contains prior cal_01 measured K/level selections, PC variant/library
  evidence, target replay/load source and commissioning reports. No branch switch.
- Implemented serial raw audit_recordings.m using observed path/device/clock IDs.
- Completed 13-file audit; outputs saved under the required data/S4/F1/gate_a/analysis/new_mat_exports root. Raw Gate_A remains unchanged.

## Discoveries
Filenames saying 000pct are not level evidence. Nominal levels map to recorded K
using the explicit lab cal_01 selections. Calibration last-five-second common
coverage must show controller idle and constant applied K. K=0 has nonzero overhead.
At 100%, 200 unique valid results across 10 IDs execute 5 iterations/status 2.
Controller overrun counter increases 80, load counter does not increase. Concurrent
RTOS turnaround is not the solve: next recorded call matches with counter+1 and
about tens of microseconds of task overhead. Need verify all captures separately.

## Decisions
Use no interpolation or outlier removal; keep native samples. Nearest-rank
percentiles, report their definition. Preserve 11 calibration trials including two
extra K candidates and all dry-run results; select nine levels by explicit K map.
Next-call turnaround is an evidence-backed capture association, not a universal
rule and not a substitute for build/recorder manifests. Status 2 at fixed cap is
not convergence or full-plan usability certification.

## Outcomes
Completed: 11 valid idle attempts, nine measured candidate levels, both supplied
200-solve dry-run arms (10 records x20), all actual iterations=5/status2. Each arm
adds80 controller overruns and0 load overruns. All400 next-call counter associations
and every per-record repetition count checked. Source MAT SHA256s stored separately
from archived MF4 identities. Presentation CSVs, raw audit MAT/tables, requirements
matrix and REPORT.md generated; maintainable runner/formatter added and analyzed.
First save attempt hit the existing S4-root storage guard; corrected the output
location without weakening the guard. No raw file, target code, model or solver
cache was changed. No all-family S4 completion or S6 verdict is claimed.
