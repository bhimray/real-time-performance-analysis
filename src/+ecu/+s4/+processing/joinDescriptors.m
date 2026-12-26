function combined = joinDescriptors(dataset)
%JOINDESCRIPTORS Pair launch descriptors to labels without merging trajectories.
keys = {'instance','recording','k'};
labels = dataset.Labels;
descriptors = dataset.Descriptors;

assert(height(unique(descriptors(:,keys))) == height(descriptors), ...
    'ecu:s4:DescriptorKeys', 'Duplicate descriptor launch keys.');

descriptors.DescriptorPresent = true(height(descriptors),1);
combined = outerjoin( ...
    labels, ... % all matching along with not matching
    descriptors, ... % doesn't match with labels, drop it
    Keys=keys, ... % what to compare
    MergeKeys=true, ...
    Type="left");

assert(height(combined) == height(labels) && all(combined.DescriptorPresent == 1), ...
    'ecu:s4:DescriptorPairing', 'Every label needs exactly one descriptor launch row.');
end
