# SCALEXIO lab snapshot | 2026-12-29

Saved lab projects and acquisition evidence for the R2024b checkout. The subfolders reproduce folders beside the original checkout. Use Git LFS before restoring. On Windows, clone to a short path with git clone -c core.longpaths=true to support long generated filenames. From the repository root run:

    git lfs pull
    git lfs fsck

Verify the original file hashes against SHA256SUMS from this directory. Copy the desired folders to a separate lab workspace beside the checkout. Keep the original folder names and relative locations. Do not overwrite live projects. Rebind absolute paths, hardware and installed dSPACE tools on a different machine. Review the tracked config/local.json for lab-specific paths.

- GateA_workload, GateA_workload_No_Load and GateA_workload_Sustained_Load_Test contain saved ControlDesk experiments, layouts, variable descriptions and finalized MF4 files. The snapshot was taken during acquisition. Unsaved UI state, temporary recordings and locks are excluded. A recording duplicated across experiments counts once. Identify runs by hash and recorded metadata.
- Project_001_GATE_A_PREP contains the three ConfigurationDesk applications with build results. Project_002 and Project_003_Bim-CURRENT_PROJECT retain the associated platform setup and profiling evidence. The scenario files, measurement layout and profile export are included at their original relative paths.
- ECUControl contains the generated offline solver source, build metadata, host binaries and memory load setup. Restore to the checkout parent for the existing build scripts. Rebuild with the specified toolchain if paths or versions change. The host and target tool installations are external dependencies.
- The S4 dataset is stored separately at ../../data/S4/F1/dataset. Keep raw inputs unchanged. See the [S6 evidence register](../../docs/build-and-platforms/S6_PRESENTATION.md) and [collection procedure](../../docs/build-and-platforms/S6_SCALEXIO_PROCEDURE.md).

SHA256SUMS covers the copied source files and excludes this guide and the checksum list itself. Run 1 is the latest finalized formal sustained recording in this snapshot.
