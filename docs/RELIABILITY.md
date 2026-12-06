# Reliability

Use explicit project state, deterministic scenario/configuration, and documented
solver initialization. Keep raw-first immutable run storage, validation status,
build/source identity, and failure evidence. See [run records](RUN_RECORDS.md) and
[simulation pipeline](SIMULINK_RUN_PIPELINE.md).

Treat tool connectivity, compilation, simulation, logging, numerical validity,
replay, and target timing as separate checks. Preserve recoverable model/source
baselines and unrelated user edits. Serialize native solver runs until parallel
safety is demonstrated. Recovery must not silently change the experiment protocol.
