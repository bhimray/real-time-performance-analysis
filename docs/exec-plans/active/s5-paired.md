# S5 paired intervention implementation
2026-12-31. [Approved design](../../data-and-analysis/S5_IMPLEMENTATION_PLAN.md).
## Progress
Audit S4 inputs, acquire compatible desktop training trajectories explicitly, freeze selection, replay prior caps, validate anchors, propagate, process, plot.
## Discoveries
The F1 manifest points to a five-state configuration. The branch requires six states. No implicit conversion.
## Decisions
Preserve DEV-02/04/07. Use separate delayed A6 desktop execution for DEV-08/09. Keep S3b numerical rules. No target build, deployment or changes to recordings.
## Outcomes
Verify deterministic selection, normalized shifting, paired estimates, bounds and saved data with MATLAB tests. Require independent replay agreement before reporting scientific results.

## Implementation evidence
The staged runS5 interface and [run guide](../../../scripts/s5/README.md) cover acquisition through saved-data figures. The S4 F1 audit found 20 readable warm training files with incompatible five-state configuration. Dedicated online and MIRROR binaries were built in separate S5 folders.
MATLAB R2026a passed five tests in tests/s5/testS5.m. A temporary F1/1 training trajectory yielded eight engaged, zero inactive and four selected easy records. The completed k=8 case exercised the joint anchor, six caps, all variants and follow-up schedules. k=72 and 96 ended at the cap without convergence. Nine selected jobs remain pending. See data/S5/pilot_F1_0001 for the isolated partial verification. Do not use the pilot to infer population effects.
## Next step
Run the full training acquisition explicitly under a single selected formulation. Review coverage before freezing selection. Revisit cap-200 nonconvergence before interpreting the eligible subset. Compare against external S4 labels only if a compatible campaign is available.
