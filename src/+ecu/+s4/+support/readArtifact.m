function artifact = readArtifact(file)
%READARTIFACT Read a single explicitly named S4 saved artifact.
saved = load(file,'artifact');

assert(isfield(saved,'artifact') && isstruct(saved.artifact), ...
    'ecu:s4:Artifact', 'Expected MAT variable artifact.');

artifact = saved.artifact;
end
