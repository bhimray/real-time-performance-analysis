addpath(fullfile(pwd, 'scripts'));

folder = fullfile(pwd, 'results', 'VEOS');
inputFile  = fullfile(folder, 'rec1_026.mat');
outputFile = fullfile(folder, 'rec1_026_readable.mat');

[signals, channelDictionary, recordMetadata, horizon] = ...
    convert_veos_recording(inputFile, outputFile);