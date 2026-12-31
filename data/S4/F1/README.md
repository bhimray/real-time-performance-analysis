# F1 — S4 pilot setup

Configuration definitions, not acquired results. Source: the current scalexio_model_lab checkout; generated in memory by src/+ecu/+s4/+preparation/prepareInstances.m and exportCampaign.m using the existing scenario generator. No solver or hardware run was performed.

Pilot: F1_0001_warm_run01, seed 1001, one repetition. campaign.json contains schema_version, family, data_root, units and jobs; F1_0001.json contains the unchanged instance definition. Read with json.load or MATLAB jsondecode. Existing campaign files are protected from overwrite.

Producer: [S4 preparation](../../../src/+ecu/+s4/+preparation/). Follow scripts/s4/preparation/run_prepare_instances.m, then run_export_campaign.m; select instance 1, warm, one repetition for this pilot. Live mappings, application identity, channel selection and MAT export remain unverified.

- [acquisition](acquisition/README.md)

- [dataset](dataset/README.md)

- [Isolated run tests](isolated_runs/README.md)

- [MeasurementData](MeasurementData/README.md)

- [expansion](expansion/README.md)

- [gate_a](gate_a/README.md)

- [isolated_runs](isolated_runs/README.md)

- [processing](processing/README.md)

- [rate_fits](rate_fits/README.md)

- [state_dependence](state_dependence/README.md)

- [state_sweep](state_sweep/README.md)

- [studies](studies/README.md)

- [analysis](analysis/README.md)

- [descriptors](descriptors/README.md)
