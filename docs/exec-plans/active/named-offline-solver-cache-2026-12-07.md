# Named offline solver cache

## Purpose and scope
2026-12-07: Replace hash-based offline-solver cache validation with readable profile
names and direct settings comparisons. Build the replay solver once when CasADi
works. No S3b analysis, simulation, equation, numerical setting or controller
baseline/deviation correction is authorized by this maintenance task.
Existing paths replay, reference_mirror, reference_project and test_* stay readable.
The general controller builder remains outside this offline-only change.

## Plan
1. Replace offline factory fingerprints with saved buildSettings: full build
   configuration, stable toolchain/environment, and explicit OCP source contents.
2. Update cache inspection and document compatibility. Old fingerprint-only
   records require one rebuild; never relabel them as verified compatible.
3. Verify only affected files and settings comparison behavior.
4. Check CasADi, then build the replay profile once and check cache reuse without
   solving. If native allocation fails, stop build attempts and report it.

## Progress
- Implemented the cache policy and status fields. Three-file static checks passed
  with zero syntax errors; focused checks passed for compiler-timestamp stability,
  changed-configuration invalidation and study-script exclusion.
- Build pending: a one-variable CasADi SX allocation still fails in the connected
  MATLAB session with Cannot allocate pointer. No rebuild attempted around it.

## Discoveries
The former fingerprint included every src/config/scripts/experiments MATLAB file.
Output-folder edits therefore invalidated a solver. The factory now uses only
build-relevant sources; result/plot/runner edits do not enter the settings record.
The compiler probe timestamp is excluded. Library/toolchain provenance is retained.

## Decisions
Use existing descriptive directories and compare original settings/source text,
without generating an offline SHA signature. Preserve genuine OCP source and
configuration invalidation. Keep existing cache files until a new build can run.

## Outcomes
Build and native cache loading remain unverified until CasADi works. No studies
or recording-derived results have been generated. Recovery: restore only the three
changed MATLAB files; leave recordings and other solver caches unchanged.
