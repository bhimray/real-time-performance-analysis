function manifest = validateManifest(manifest)
%VALIDATEMANIFEST Verify declared Family 1 provenance without inferring splits.
required = ["Instance","Split","Recording","ReadableFile","ConfigFile", ...
    "InstanceFile","FrozenEvidenceFile","SampleMapFile","DescriptorFile","RunEvidenceFile","BuildIdentity"];

assert(istable(manifest) && all(ismember(required, string(manifest.Properties.VariableNames))), ...
    'ecu:s4:Manifest', 'Missing manifest columns. See scripts/s4/RECORDING_CONTRACT.md.');
assert(all(manifest.Instance >= 1 & manifest.Instance <= 200 & mod(manifest.Instance,1) == 0), ...
    'ecu:s4:Instance', 'Development instance IDs must be integers in 1:200.');

for name = required(2:end)
    manifest.(name) = string(manifest.(name));
    manifest.(name)(ismissing(manifest.(name))) = "";
end
% Resolve only file-reference columns. BuildIdentity remains acquisition provenance.
fileColumns = ["ReadableFile","ConfigFile","InstanceFile","FrozenEvidenceFile", ...
    "SampleMapFile","DescriptorFile","RunEvidenceFile","SourceRunManifest"];
for column = fileColumns
    if ismember(column, string(manifest.Properties.VariableNames))
        for row = 1:height(manifest)
            manifest.(column)(row) = ecu.s4.support.dataPath(manifest.(column)(row));
        end
    end
end
expected = repmat("training", height(manifest), 1);
expected(manifest.Instance >= 151) = "calibration";

assert(all(manifest.Split == expected), 'ecu:s4:Split', 'Instance and declared split disagree.');
assert(numel(unique(manifest.Recording)) == height(manifest), ...
    'ecu:s4:Recording', 'Each recording must have a unique manifest row.');
assert(all(strlength(manifest.BuildIdentity) > 0), ...
    'ecu:s4:BuildIdentity', 'Supply a verified recording build identity.');
end
