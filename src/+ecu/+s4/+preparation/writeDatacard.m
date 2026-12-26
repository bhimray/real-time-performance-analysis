function writeDatacard(dataset, folder)
%WRITEDATACARD Document actual dataset coverage/provenance, not assumed completion.
if strlength(folder) == 0
    return
end
file = fullfile(folder,'v1_datacard.md');
fid = fopen( ...
    file, ...
    'w', ...
    'n', ...
    'UTF-8');

assert(fid >= 0, 'ecu:s4:Datacard', 'Cannot write the dataset card.');

cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'# Family 1 dataset v1\n\n');
fprintf(fid,'Scope: retained five-state N40 physical-input baseline. Reference profile: %s.\n\n',dataset.ReferenceProfile);
fprintf(fid,'Manifest rows: %d. Label rows: %d. Descriptor launches: %d.\n\n', ...
    height(dataset.Manifest),height(dataset.Labels),height(dataset.Descriptors));
if isfield(dataset,'AssemblyReport')
    fprintf(fid,'Assembled recordings: %d. Preparation exclusions: %d. Missing outcome evidence: %d.\n\n', ...
        nnz(dataset.AssemblyReport.Status == "assembled"), ...
        nnz(dataset.AssemblyReport.Status == "blocked_preparation"), ...
        nnz(dataset.AssemblyReport.OutcomeStatus == "unavailable"));
    fprintf(fid,'Inspect assembly_coverage.csv, descriptor_availability.csv and dataset_readiness_HT/HF.csv. Missing outcome evidence is unavailable, not a successful closed-loop outcome.\n\n');
end
if isfield(dataset,'TableOutputFolder') && strlength(dataset.TableOutputFolder) > 0
    fprintf(fid,'Combined A8 tables and recording-row identity map: %s.\n\n',dataset.TableOutputFolder);
end
fprintf(fid,'First batch expects training IDs 1–20 and calibration IDs 151–160. Actual IDs: %s.\n\n', ...
    mat2str(unique(dataset.Manifest.Instance).'));
if isfield(dataset,'Cohort') && isfield(dataset.Cohort,'Mode') && ...
        dataset.Cohort.Mode == "selected_analysis_records"
    fprintf(fid,'Scope: SELECTED ANALYSIS COHORT, not the full S4 dataset. %s\n\n',dataset.Cohort.Note);
    fprintf(fid,'The recording index declares identities/splits; saved selections retain matching configuration. Seed files/build identity are not newly certified by this assembly.\n\n');
    fprintf(fid,'k is the verified direct resultJobTick. source_record_index preserves the native recording row; no selected-row renumbering is used.\n\n');
    fprintf(fid,'Run outcomes absent from explicit evidence remain NaN/unavailable. Timing is not inferred from labels or file existence. See dataset_readiness.mat and dataset_readiness_HT.csv.\n\n');
    fprintf(fid,'Selected reference route: %s. Reference root: %s.\n\n',dataset.ReferenceRoute,dataset.ReferenceRoot);
else
    fprintf(fid,'The manifest supplies original recordings, seeds/instance files, build identity and supplementary evidence. Tables retain each recording as a separate trajectory.\n\n');
end
fprintf(fid,'Preparation: scripts/s4/preparation; processing: scripts/s4/processing. MAT variable: artifact. Summary/plotting does not launch a solver.\n\n');
fprintf(fid,'Unknown/unresolved reference outcomes and missing feature sources are not passes. Inspect saved statuses and descriptor ActivityVerified before using history features.\n');
end
