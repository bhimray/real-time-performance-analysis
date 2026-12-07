# Run Directories

Scientific outputs use ecu.io.dataRoot(), default project/data. Public runners
group results by S3a-S8b, analysis and recording name/number. Repeating the same
analysis replaces only that recording's derived output; there are no UUIDs or
version counters. Other recordings/analyses and raw inputs remain untouched.

Outputs use processed/tables/figures/reports/logs as appropriate. Simulation
retains its established data/metadata schema in the recording-specific folder.
Manifests retain input identities, configuration hashes and processing status.
An output containing an input file is refused before anything is removed.

For generic replay exports use save_results(results,parent,RecordingName="rec1_041_warm")
when the input filename does not identify the recording. The existing two-argument
API still derives the name from results.Source. Native simulation retains its
settings lock; overlapping executions are unsupported and rejected where locked.

See [reproduction](REPRODUCING_RESULTS.md) and [folder guide](../FOLDER_GUIDE.md).
Old completed plans describe historical behavior, not the current overwrite rule.
