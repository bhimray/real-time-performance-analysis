function dataset = loadDataset(file)
%LOADDATASET Validate the saved A8-compatible S4 table bundle and its keys.
saved = load(file, 'artifact');
dataset = saved.artifact;

assert(all(isfield(dataset, {'Labels','Descriptors','ColumnSets','Manifest'})), ...
    'ecu:s4:Dataset', 'Expected the S4 dataset artifact, not arbitrary S3b tables.');

labels = dataset.Labels;
keys = {'instance','recording','k','start'};

%% assertion
assert(all(ismember(keys, labels.Properties.VariableNames)) && ...
    height(unique(labels(:,keys))) == height(labels), ...
    'ecu:s4:Keys', 'Label identities must be unique by instance/recording/k/start.');
assert(all(string(labels.family) == "F1") && ... %% only for family1
    all(ismember(string(labels.split), ["training","calibration"])), ...
    'ecu:s4:Cohort', 'Only declared Family 1 development rows are accepted.');

expected = repmat("training", height(labels), 1); %% currently 1644 is labels height
expected(labels.instance >= 151) = "calibration"; %% also checking if the instances are greater than 151

assert(all(string(labels.split) == expected), 'ecu:s4:Split', 'Instance/split mismatch.');

assert(all(labels.instance >= 1 & labels.instance <= 200) && ...
    all(mod(labels.instance,1) == 0), 'ecu:s4:Instance', 'Invalid numeric development instance identity.');


dataset.SourceFile = string(file);
end
