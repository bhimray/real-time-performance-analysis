# Code consolidation â€” 2026-12-06

## Purpose and boundaries
Audit maintained MATLAB sources, group related entry points, remove confirmed
scratch code and share duplicate infrastructure. Preserve DEV-01 through DEV-14
and all S3b numerical/reference/label semantics. No model edits, data changes,
solver builds or target execution. Relevant requirements: reproducible S3a/S3b
workflows; this does not close assignment GAPs or certify target behavior.

## Progress
- [x] Read instructions, requirements/baseline and coding standards.
- [x] Scan maintained MATLAB callers and inspect deletion candidates.
- [x] Preserve changed/deleted originals, consolidate paths/helpers, update docs.
- [x] Run Code Analyzer, path/call resolution and hashing/import regression checks.
- [x] Save outcomes and commit the verified scope.

## Discoveries and decisions
No byte-identical MATLAB files were found. No text callers is insufficient proof
of dead code: public runners, model callbacks and platform adapters are retained.
File SHA256 implementations duplicate work; retain public APIs and share streaming
implementation. Text/config fingerprints hash different payloads and stay separate.
Group recording converters/runners and analysis runners by responsibility. Keep
project startup and integration initialization at their established hook paths.

## Recovery and outcomes
Originals are recoverable from the starting Git commit and the scoped ZIP archive.
Next: execute the scoped moves and checks; no numerical campaign needs repeating.

## Outcomes
Grouped 13 entry points without renaming public functions; deleted two confirmed
scratch files after scoped archive verification. Two legacy file-hash APIs now
delegate to one streaming implementation. Sixteen changed MATLAB files passed
Code Analyzer with no errors/warnings (two informational notices retained).
Independent checksum fixture and existing offline/import regression passed.
Numerical S3b modules and model files were not changed. All 72 no-caller
candidates were recorded rather than automatically deleted. See the usage audit.
Next user step: rerun startup_project to refresh paths, then use existing runners.
