projectRoot = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(projectRoot, 'scripts'));

folder = fullfile(projectRoot, 'results', 'VEOS');

for record = 41
    inputFile = fullfile(folder, 'a6', 'warm', 'rec1_0' + string(record) + '_warm.mat');
    outputFile = fullfile(folder, 'a6', 'warm', 'rec1_0' + string(record) + '_warm_readable.mat');
    % inputFile = fullfile(folder, 'rec1_0' + string(record) + '_warm.mat');
    % outputFile = fullfile(folder, 'rec1_0' + string(record) + '_warm_readable.mat');
    [signals, channelDictionary, recordMetadata, horizon] = ...
        convert_veos_recording(inputFile, outputFile);
end

for record = 42
    inputFile = fullfile(folder, 'a6', 'cold', 'rec1_0' + string(record) + '_cold.mat');
    outputFile = fullfile(folder, 'a6', 'cold', 'rec1_0' + string(record) + '_cold_readable.mat');
    % inputFile = fullfile(folder, 'rec1_0' + string(record) + '_cold.mat');
    % outputFile = fullfile(folder, 'rec1_0' + string(record) + '_cold_readable.mat');

    [signals, channelDictionary, recordMetadata, horizon] = ...
        convert_veos_recording(inputFile, outputFile);
end