% Plot the A6 applied input and solver timing for the recording below.
projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(projectRoot, 'src'));

readableFile = fullfile(ecu.io.legacyResults(string(projectRoot)), 'VEOS', 'A6', ...
    'rec1_041_warm_readable.mat'); % Use rec1_042_cold_readable.mat for the cold run.
timeWindow_s = [0 1]; % Set to [] to show the full recording.

[fig, axesList] = ecu.veos_analysis.plot_a6_applied_input( ...
    readableFile, TimeWindow_s=timeWindow_s);
