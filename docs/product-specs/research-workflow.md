# Research workflow

Use the [current implementation baseline](../references/implementation-baseline-and-deviations.md) for development and regression checks. Version 5 remains the assignment specification; its differences do not authorize automatic model changes.

Measure how controller computation choices affect vehicle control performance and
ECU-level timing. Keep desktop, replay, VEOS, and SCALEXIO outcomes distinguishable.

Select a deterministic scenario, explicit configuration, build, and initialization.
Use the existing experiment runner and signal contracts. Preserve raw output,
validate required logging, and analyze saved records offline. Record failed runs.

Report tracking, constraints, solver outcomes, and timing with their applicable
requirements and clocks. Numerical solver success alone does not prove collision
avoidance or target deadline compliance. See [experiment stages](../data-and-analysis/EXPERIMENT_STAGES.md)
and [open questions](../policies/OPEN_QUESTIONS.md) for unresolved protocol decisions.
