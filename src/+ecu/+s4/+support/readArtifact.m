function artifact = readArtifact(file)
%READARTIFACT Read a single explicitly named S4 saved artifact.
saved = load(file,'artifact');

assert(isfield(saved,'artifact') && isstruct(saved.artifact), ...
    'ecu:s4:Artifact', 'Expected MAT variable artifact.');

artifact = saved.artifact;
if all(isfield(artifact, {'Manifest','Selections','Issues'}))
    % Prepared artifacts carry portable data references; readers receive local paths.
    artifact.Manifest = ecu.s4.preparation.validateManifest(artifact.Manifest);
    for index = 1:numel(artifact.Selections)
        if ~isempty(artifact.Selections{index})
            selection = artifact.Selections{index};
            selection.SourceFile = ecu.s4.support.dataPath(selection.SourceFile);
            selection.ManifestRow = artifact.Manifest(index,:);
            artifact.Selections{index} = selection;
        end
    end
    % The saved snapshot identifies configuration, selected problems and full history.
    artifact.PreparedHash = string(ecu.io.fileSha256(file));
end
end
