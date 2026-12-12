# dSPACE project files - start here

**Choose a platform -> open matching GitHub code -> obtain the matching package -> place files -> inspect saved results or reproduce the workflow.**

## 1. Open the code and choose your platform

1. Open the [complete project README](https://github.com/bhimray/real-time-performance-analysis/blob/refactor/reproducible-workflows-2026-12-06/README.md). Follow its numbered steps from controller design through S3b reporting.
2. Select the platform below. Click **frozen code** for the inspected revision; use the branch link only when following ongoing changes.

| Choose | Open branch | Open frozen code | Open the model/project and instructions |
|---|---|---|---|
| SCALEXIO | [WEEK4_SYS/SCALEXIO](https://github.com/bhimray/real-time-performance-analysis/tree/WEEK4_SYS/SCALEXIO) | [8d8d4dd](https://github.com/bhimray/real-time-performance-analysis/tree/8d8d4dd075540c119197d12704295733b31f27b8) | [Models](https://github.com/bhimray/real-time-performance-analysis/tree/8d8d4dd075540c119197d12704295733b31f27b8/integrations/aurelion/project_2/Simulation/Models); [build instructions](https://github.com/bhimray/real-time-performance-analysis/blob/8d8d4dd075540c119197d12704295733b31f27b8/docs/BUILD_TARGETS.md) |
| VEOS | [WEEK4_SYS/VEOS](https://github.com/bhimray/real-time-performance-analysis/tree/WEEK4_SYS/VEOS) | [20b0a1b](https://github.com/bhimray/real-time-performance-analysis/tree/20b0a1bbe52ba2b8e7b6a4dca57fd406d0158692) | [Models](https://github.com/bhimray/real-time-performance-analysis/tree/20b0a1bbe52ba2b8e7b6a4dca57fd406d0158692/integrations/aurelion/project_2/Simulation/Models); [Windows VEOS instructions](https://github.com/bhimray/real-time-performance-analysis/blob/20b0a1bbe52ba2b8e7b6a4dca57fd406d0158692/docs/WINDOWS_VEOS_WORKFLOW.md) |
| LAB / SCALEXIO lab adaptation | [scalexio_model_lab](https://github.com/bhimray/real-time-performance-analysis/tree/scalexio_model_lab) | [53d9f4d](https://github.com/bhimray/real-time-performance-analysis/tree/53d9f4d0b61a726f5fd2588dd45415fcd7555e83) | [project_3 models](https://github.com/bhimray/real-time-performance-analysis/tree/53d9f4d0b61a726f5fd2588dd45415fcd7555e83/integrations/aurelion/project_3/Simulation/Models); [project_4 models](https://github.com/bhimray/real-time-performance-analysis/tree/53d9f4d0b61a726f5fd2588dd45415fcd7555e83/integrations/aurelion/project_4/Simulation/Models); [platform README](https://github.com/bhimray/real-time-performance-analysis/blob/53d9f4d0b61a726f5fd2588dd45415fcd7555e83/platforms/scalexio/README.md) |
| Maintained S3b analysis | [Analysis branch](https://github.com/bhimray/real-time-performance-analysis/tree/refactor/reproducible-workflows-2026-12-06) | [392c39a](https://github.com/bhimray/real-time-performance-analysis/tree/392c39a8b5945b851792631b60fdd25f92a1c3e9) | [S3b workflow README](https://github.com/bhimray/real-time-performance-analysis/blob/392c39a8b5945b851792631b60fdd25f92a1c3e9/scripts/s3b/README.md) |
| Previously shared S3b summary snapshot | [d2f60f9 code](https://github.com/bhimray/real-time-performance-analysis/tree/d2f60f97d6c1562bb03eecac88f1c6509a4a8498) | [Commit record](https://github.com/bhimray/real-time-performance-analysis/commit/d2f60f97d6c1562bb03eecac88f1c6509a4a8498) | [Data/table guide](https://github.com/bhimray/real-time-performance-analysis/blob/d2f60f97d6c1562bb03eecac88f1c6509a4a8498/data/S3b/analysis/S3B_ANALYSIS_DATA_GUIDE.md) |

3. Keep each platform's Simulink model, initialization and integration project with its branch. Reuse shared controller/analysis code only where the versioned contracts match. The inspected controller dynamics, configuration and OCP setup match across these platform snapshots; the Simulink/integration layouts differ.
4. For LAB, obtain the intended `project_3` or `project_4` model and compatible dSPACE release from the maintainer/build record. Do not choose one solely because its filename is `ASM_Traffic.slx`.
5. Use the maintained analysis checkout for `scripts/s3b`; follow an older package's matching revision for older layouts. Do not mix generated solver binaries between platform branches.

## 2. Locate or request the dataset

1. Open [this dSPACE Box folder](https://utdallas.box.com/s/ucqf7l5k56g7mlnyweet8h9c5zot17rq). Sign in or request access from **Bimlendra Ray**.
2. Look for the named folder below. Open its `README.md`, check its code/configuration identity and download only the required package. Use the folder names to navigate in Box; relative README paths below are for the extracted package, not invented Box subfolder URLs.

| Need | Locate / request | Check availability before proceeding |
|---|---|---|
| Shared Family 1 SCALEXIO S3b study | `S3B_SCALEXIO_DATA` | Verify the actual uploaded recordings, preparation, selection and saved studies against its README |
| SCALEXIO v1 | Ask Bimlendra for the locally held v1 package | Do not assume it has been uploaded to Box |
| Earlier VEOS work | `S3B_VEOS_V1.0_Fixed_OneStepShift` | The previous dataset may be absent; request its archive and matching code/configuration if needed |
| LAB work | Use the matching SCALEXIO data; request the intended lab build identity | Additional recordings will be collected as the project progresses; do not assume a separate complete LAB dataset exists |
| Solver/build files | `Supporting build files (solver)` or the dataset's named solver folder | Read its README; obtain the matching configuration/build record and compiler/platform identity |
| Shared scenario inputs | Dataset `data/shared/scenarios/a6/fixed_test/` where supplied | Keep the exact road/scenario instance with the corresponding recordings |
| Reports/presentations/setup | Open the named supporting documents in this folder | Treat unuploaded latest slides/reports as unavailable, not as completed evidence |

3. If an input is absent, request it before running its dependent step. Do not replace missing recordings, references, traces or configuration with dummy files.
4. Obtain software licenses and compatible MATLAB/dSPACE tooling separately; downloading data does not install those products.

## 3. Place the downloaded files

1. Clone the selected analysis revision using the complete project README.
2. Extract `S3B_SCALEXIO_DATA`. Copy its **data contents** into the analysis checkout's `data/`, without creating `data/data/`:

   ```text
   dSPACE/                                      navigate the shared folder
   ├── README.md                                use this entry
   ├── S3B_SCALEXIO_DATA/                        verify uploaded package
   │   └── data/                                copy contents to <checkout>/data/
   │       ├── S3b/
   │       │   ├── README.md
   │       │   ├── RECORDED_DATA/                original MAT recordings
   │       │   │   └── README.md                 recording channels and origin
   │       │   └── analysis/
   │       │       ├── README.md                 open the data map
   │       │       ├── S3B_ANALYSIS_DATA_GUIDE.md  variables, tables and readers
   │       │       ├── PREPARED_DATA_GUIDE.md     preparation/access examples
   │       │       ├── <recording>/              open its README, then child README
   │       │       ├── selected_checks/          saved objective reports
   │       │       └── reporting/                saved certificate/campaign
   │       └── shared/scenarios/a6/fixed_test/   matching scenario inputs
   ├── S3B_VEOS_V1.0_Fixed_OneStepShift/          historical; may be absent
   ├── Supporting build files (solver)/         inspect the solver-folder README
   └── Reports, presentations and setup guides/ navigate actual uploaded items
   ```

3. Preserve original recordings. Keep different dataset versions with the same recording names in separate data roots until compatibility is established.
4. In MATLAB, change Current Folder to the analysis checkout root and run:

   ```matlab
   startup_project
   dataRoot = ecu.io.dataRoot();
   analysisRoot = fullfile(dataRoot, "S3b", "analysis");
   disp(dataRoot)
   dir(fullfile(dataRoot, "S3b", "RECORDED_DATA", "*.mat"))
   dir(fullfile(analysisRoot, "*", "selection", "*_selected_records.mat"))
   ```

5. If the files are elsewhere, set `data_root` in your machine-local profile to the directory containing `S3b` and `shared`, then repeat the location checks. Follow the complete project README for profile creation and dependencies.

## 4. Inspect saved results without rerunning a solver

1. Open the downloaded `data/S3b/analysis/README.md` and `S3B_ANALYSIS_DATA_GUIDE.md`.
2. Open the desired recording's `README.md`; follow its child README to the study files.
3. Check `which ecu.s3b.summary.summaryOnlineReplay` in MATLAB. If the helper exists, run `run_summary_online_replay`. If absent, use the read-only replay-table fallback in **step 6 of the complete project README**; the helper is not included in the inspected published snapshots. Do not rerun online replay just to obtain a summary.
4. Run the other saved-result summaries one at a time:

   ```matlab
   run_summary_cap_study
   run_summary_refinement
   run_summary_reference
   run_summary_labels
   run_summary_descriptors
   ```

5. Inspect the resulting MATLAB tables. Compare matching recording/sample/start/profile identities; read status/error fields alongside timing and iterations.
6. Open `<recording>/run_write_tables/labels.csv` and `descriptors.csv` for exported tables. Read the data guide before joining them; retain original `k` and warm/cold `start`.
7. Open `analysis/selected_checks/README.md` and `analysis/reporting/README.md`. Follow the named report folder and read the saved certificate/campaign. Keep failed, blocked, unverified and missing outcomes visible.

## 5. Reproduce calculations only when intended

1. Open the complete GitHub README; finish its code checkout, dependency, data placement and configuration-matching steps first.
2. Obtain a compatible archived desktop solver cache or explicitly build the required profile. Read the solver-folder README; match `offline_build.mat`, `ocp.json`, generated code and compiled files. Do not use a desktop cache as a SCALEXIO target archive.
3. Review the variables at the top of every runner. Set the data/config roots, warm/cold starts, reference profile and output directory. Use `allowBuild=false` for reuse-only execution. Enable building only when rebuilding deliberately.
4. Follow this dependency tree. Run a producer only when its inputs exist and regeneration is intended:

   ```text
   raw MAT recordings
     └── run_prepare_recordings -> preparation/<recording>_readable.mat
           └── run_prepare_selected_records -> selection/<recording>_selected_records.mat
                 ├── run_online_replay -> run_online_replay/.../online_replay.mat
                 │     ├── run_refinement -> run_refinement/.../refinement.mat
                 │     └── run_reference -> run_reference/<variant>/.../references.mat
                 │           └── check 10 -> declared reference choice
                 │                 └── run_labels -> run_labels/labels.mat
                 ├── run_cap_study -> offline_tools/cap_study/cap_study.mat
                 └── run_descriptors -> run_descriptors/descriptors.mat
                       labels + descriptors
                         └── run_write_tables -> labels.csv + descriptors.csv
                               required saved evidence
                                 └── individual checks -> saved check reports
                                       ├── run_instrument_certificate
                                       └── run_campaign_summary
   ```

5. Open the exact producer and detailed workflow using these links:

| Do this | Open code at the analysis snapshot | Find its output below each recording |
|---|---|---|
| Prepare full recordings | [run_prepare_recordings.m](https://github.com/bhimray/real-time-performance-analysis/blob/392c39a8b5945b851792631b60fdd25f92a1c3e9/scripts/s3b/preparation/run_prepare_recordings.m) | `preparation/` |
| Save selected frozen problems | [run_prepare_selected_records.m](https://github.com/bhimray/real-time-performance-analysis/blob/392c39a8b5945b851792631b60fdd25f92a1c3e9/scripts/s3b/preparation/run_prepare_selected_records.m) | `selection/` |
| Replay selected problems | [run_online_replay.m](https://github.com/bhimray/real-time-performance-analysis/blob/392c39a8b5945b851792631b60fdd25f92a1c3e9/scripts/s3b/offline_tools/run_online_replay.m) | `run_online_replay/sample_000001/` - a batch container |
| Study iteration caps | [run_cap_study.m](https://github.com/bhimray/real-time-performance-analysis/blob/392c39a8b5945b851792631b60fdd25f92a1c3e9/scripts/s3b/offline_tools/run_cap_study.m) | `offline_tools/cap_study/` |
| Refine saved replay iterates | [run_refinement.m](https://github.com/bhimray/real-time-performance-analysis/blob/392c39a8b5945b851792631b60fdd25f92a1c3e9/scripts/s3b/offline_tools/run_refinement.m) | `run_refinement/sample_<id>/<start>/` |
| Generate MIRROR/PROJECT references | [run_reference.m](https://github.com/bhimray/real-time-performance-analysis/blob/392c39a8b5945b851792631b60fdd25f92a1c3e9/scripts/s3b/offline_tools/run_reference.m) | `run_reference/<variant>/sample_<id>/<start>/` |
| Create labels | [run_labels.m](https://github.com/bhimray/real-time-performance-analysis/blob/392c39a8b5945b851792631b60fdd25f92a1c3e9/scripts/s3b/offline_tools/run_labels.m) | `run_labels/` |
| Create descriptors | [run_descriptors.m](https://github.com/bhimray/real-time-performance-analysis/blob/392c39a8b5945b851792631b60fdd25f92a1c3e9/scripts/s3b/offline_tools/run_descriptors.m) | `run_descriptors/` |
| Export paired tables | [run_write_tables.m](https://github.com/bhimray/real-time-performance-analysis/blob/392c39a8b5945b851792631b60fdd25f92a1c3e9/scripts/s3b/reporting/run_write_tables.m) | `run_write_tables/` |
| Run eligible checks/failure scenarios | [S3b workflow README](https://github.com/bhimray/real-time-performance-analysis/blob/392c39a8b5945b851792631b60fdd25f92a1c3e9/scripts/s3b/README.md) and the complete project README check table | `analysis/selected_checks/`, per-recording `checks/` and declared runner outputs |
| Assemble reports | [Reporting scripts](https://github.com/bhimray/real-time-performance-analysis/tree/392c39a8b5945b851792631b60fdd25f92a1c3e9/scripts/s3b/reporting) | `analysis/reporting/<recording-batch>/` |

6. To request both reference variants, set `referenceProfiles=["reference_mirror","reference_project"]` in the reference runner. To generate only PROJECT, set `referenceProfiles="reference_project"`. Match labels/checks to the declared variant afterward; do not assume existing outputs are skipped on rerun.
7. Inspect returned `Status`, `Reason`, errors and output paths after every objective. Stop at unavailable evidence; do not treat saved files or script existence as a passing study.
8. Before rerunning, back up the derived results you need for comparison. Reruns overwrite their own recording/study outputs. Preserve raw inputs and unrelated datasets.
9. Read the README in each generated/downloaded folder for variables and producer details. Use the complete project README for all required steps and the checks' evidence/solver requirements.

## 6. Open supporting material

- Open **Add Road and Scenario** for manual road/scenario setup when provided.
- Open **acados with dspace.pptx** and **controller_implementation_and_analysis** for the available presentations.
- Open **controller_desing_validation** for the named controller-validation document; retain the actual uploaded filename.
- Open **HW2 REPORT.docx** for introductory tool exercises when provided.
- Compare `acados_solver_sfun.in.c`, `make_sfun.in.m` and `rtwmakecfg.m` only with the matching code/build version before reuse.
- Open the latest uploaded certificate/campaign/slides by their actual filenames. Request absent documents rather than assuming pending uploads are present.

## Contact and version checks

- Request data, access and matching platform/build identities from **Bimlendra Ray**.
- Recheck the live branch before new development; keep frozen commit links for reproduction.
- Match each downloaded dataset's declared source/configuration/build record. A verified GitHub link does not by itself prove which historical binary produced a recording.
- Use this README as the Box top-level entry; use GitHub for source and detailed code guides.

**Branch/commit links checked:** 11 December 2026. **Data availability:** maintainer-reported; actual Box inventory must be checked after sign-in.
