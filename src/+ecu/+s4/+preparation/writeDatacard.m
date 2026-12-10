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
fprintf(fid,'First batch expects training IDs 1–20 and calibration IDs 151–160. Actual IDs: %s.\n\n', ...
    mat2str(unique(dataset.Manifest.Instance).'));
fprintf(fid,'The manifest supplies original recordings, seeds/instance files, build identity and supplementary evidence. Tables retain each recording as a separate trajectory.\n\n');
fprintf(fid,'Preparation: scripts/s4/preparation; processing: scripts/s4/processing. MAT variable: artifact. Summary/plotting does not launch a solver.\n\n');
fprintf(fid,'Unknown/unresolved reference outcomes and missing feature sources are not passes. Inspect saved statuses and descriptor ActivityVerified before using history features.\n');
end
