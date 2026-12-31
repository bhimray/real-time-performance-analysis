# S4 preparation

The [S4 workflow](../README.md) defines the maintained execution order.

| Script | Purpose |
| --- | --- |
| run_prepare_instances | Generate the declared seeded cohort |
| run_prepare_acquisitions | Convert complete raw recordings to readable data |
| run_prepare_dataset | Prepare official k=1:8:153 jobs from the manifest |
| run_prepare_scene_metadata | Validate commanded scene metadata |
| run_studies | Resume saved per-sample replay/reference/label work |
| ../analysis/offline_tools/run_s4_descriptors | Save descriptors for the same prepared cohort |
| run_assemble_dataset | Validate and join saved trials and descriptors |
| run_expansion | Execute the separately authorized A7 expansion protocol |

run_prepare_dataset now saves each readable file's content hash and data-root-relative
reference. Old absolute S4 paths with data/S4 are resolved to the configured data
root during loading. Source build identities remain acquisition provenance.
