projectRoot = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(projectRoot, 'scripts'));

folder = fullfile(projectRoot, 'results', 'VEOS');

for record = 31
    inputFile = fullfile(folder, 'rec1_0' + string(record) + '_warm.mat');
    outputFile = fullfile(folder, 'rec1_0' + string(record) + '_warm_readable.mat');
    [signals, channelDictionary, recordMetadata, horizon] = ...
        convert_veos_recording(inputFile, outputFile);
end

for record = 30
    inputFile = fullfile(folder, 'rec1_0' + string(record) + '_cold.mat');
    outputFile = fullfile(folder, 'rec1_0' + string(record) + '_cold_readable.mat');

    [signals, channelDictionary, recordMetadata, horizon] = ...
        convert_veos_recording(inputFile, outputFile);
end