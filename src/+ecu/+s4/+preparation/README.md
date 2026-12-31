# S4 preparation functions

The [S4 workflow](../../../../scripts/s4/README.md) is the entry guide.

| Function | Responsibility |
| --- | --- |
| prepareDatasetBatch / prepareDataset | Manifest import and official frozen sample selection |
| buildDescriptors | Scene, launch and recorded-history descriptor calculation |
| runDescriptors | Prepared-cohort iteration, explicit reuse/recompute, progress report |
| descriptorIdentity | Readable/prepared/evidence/code fingerprints for saved descriptors |
| readDescriptors | Saved descriptor validation without calculation |
| assembleDataset | Saved label/descriptor identity checks and final table assembly |

The former subset assembler and its selected-table helpers were removed after
caller checks. Historical replay/reference/label evidence remains documented in the
[cleanup record](../../../../docs/exec-plans/active/s4-cohort-descriptor-refactor.md).
