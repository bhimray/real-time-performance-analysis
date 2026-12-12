# Project consistency and overwrite plan — 2026-12-06

## Purpose and scope
Reconcile missing project registrations first; align recording-based overwrite
code/tests/docs second; repair confirmed standards/interface issues third.
Preserve DEV-01 through DEV-14 and all S3b numerical calculations. Do not deploy,
save models, regenerate MAT results/labels/plots, or change compliant working code.

## Progress
- [x] Snapshot current metadata, numerical source and model bytes.
- [x] Native project missing-file check: zero missing registrations.
- [x] Repair stale paths; retain/restore valid existing platform dependencies.
- [x] Recording-based overwrite, raw-input protection, deterministic batch naming,
  collision protection and matching tests/documentation.
- [x] Clarify edited filesystem APIs; fix missing primary function help.
- [x] Seven synthetic contract tests passed; 311 MATLAB files statically analyzed.
- [x] Save evidence; reconcile this completed plan's new registered location.

## Discoveries
MCP could not attach. Installed MATLAB batch mode was the explicit fallback.
The initial repair removed 52 stale registrations and registered 209 existing
maintained files; a disappearing autosave required another missing-file check.
Native PathFolder uses File, not Folder. Broad path pruning proved unnecessarily
large; valid platform paths were recovered from the pre-task metadata snapshot.
The batch startup reported unavailable dsrt.tlc; no target configuration was changed.

## Decisions
Use supported native Project APIs, never guess hashed XML mappings. A reusable
ecu.project.reconcileFiles utility removes stale registrations without deleting
physical files. Preserve valid platform paths rather than assume they are unused.
Current outputs are recording-named and replaced per recording/analysis. Refuse
replacement if an input is inside the output or another recording batch owns it.
Default validation is static/synthetic. Existing real-data tests remain optional
integration checks and were not executed in this maintenance task.

## Outcomes and evidence
All seven code-only contract tests passed; no MAT results or plots were produced.
Changed I/O interfaces, the reconciliation utility and new test file have no Code
Analyzer findings. The full scan found legacy notices in 41 files; these are
recorded for focused review, not treated as proof of faulty code or blanket-fixed.
Thus this is not a claim of project-wide standards certification.
41 protected files are byte-identical; three offline files differ only at output
interfaces/guards. Core S3b calculation statements and model bytes are unchanged.
See refactor/project-consistency-validation-2026-12-06.json and the metadata/source
snapshot at tmp/project-consistency/before.zip in the coordination workspace.

## Recovery and next step
Unrelated working/staged changes were not reverted or committed. Use the snapshot
for scoped recovery only. Reopen the MATLAB Project to refresh a cached browser;
run ecu.project.reconcileFiles after future file moves. Review legacy static
findings only when a concrete issue warrants a scoped fix. No new numerical run
is needed for this maintenance change.
