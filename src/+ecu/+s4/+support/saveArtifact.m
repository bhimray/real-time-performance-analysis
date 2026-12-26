function saveArtifact(folder, name, artifact, options)
%SAVEARTIFACT Save one derived objective without deleting sibling evidence.
arguments
    folder (1,1) string
    name (1,1) string
    artifact (1,1) struct
    options.ExportTables (1,1) logical = true
end
if strlength(folder) == 0
    return
end

assert(isempty(regexp(name, '[^A-Za-z0-9_-]', 'once')), ...
    'ecu:s4:ArtifactName', 'Use a simple objective name.');

ecu.s4.support.ensureReadmeMap(folder);
%save mat file
save(fullfile(folder, name + ".mat"), 'artifact', '-v7.3');

% Get the field name from artifact 
% then create a CSV files for it
fields = fieldnames(artifact);
for index = 1:numel(fields)
    if options.ExportTables && istable(artifact.(fields{index}))
        %write csv files
        writetable(artifact.(fields{index}), fullfile(folder, name + "_" + fields{index} + ".csv"));
    end
end
guide = fullfile(folder, 'README.md');
if ~isfile(guide)
    text = "# " + name + newline + newline + ...
        "Derived S4 Family 1 evidence. MAT variable: artifact. CSV files expose saved tables." + ...
        newline + "Producer: src/+ecu/+s4; entry scripts: scripts/s4. " + ...
        "See the parent README and source/input identities inside the artifact. " + ...
        "Rerunning overwrites only this named objective; raw inputs are not modified." + newline;
    fid = fopen( ...
        guide, ...
        'w', ...
        'n', ...
        'UTF-8');

    assert(fid >= 0, 'ecu:s4:README', 'Cannot write the output README.');

    cleanup = onCleanup(@() fclose(fid));
    fprintf(fid, '%s', text);
end
end
