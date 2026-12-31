# S4 recording inspection

The [maintained S4 workflow](../README.md) uses prepared_dataset.mat for the full
training/calibration cohort. The copied inspection scripts in this folder use
historical per-recording selection folders and saved reference/label evidence.

| Purpose | Entry |
| --- | --- |
| Full-cohort descriptors | offline_tools/run_s4_descriptors.m |
| Full-cohort selection and assembly | ../preparation/run_prepare_dataset.m and run_assemble_dataset.m |
| Explicit time-window inspection | sample_analysis/run_s4_collect_time_window.m |
| Inspect one native channel | ../analyze_raw_data/analyze_using_identity.m |

The old subset assembly route has been removed. Historical inspection outputs do
not become the official dataset by being present under analysis/.
Existing selection/reference/label folders are retained because diagnostic tools
and saved provenance still depend on them. Their removal requires validated
replacement evidence and a migration decision.
