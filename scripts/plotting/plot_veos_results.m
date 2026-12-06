% Plot only the driving interval from the VEOS recording.
projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(projectRoot, 'scripts'), ...
        fullfile(projectRoot, 'src'), ...
        fullfile(projectRoot, 'config'));

a6_cold = 'a6/cold/';
a6_warm = 'a6/warm/';
recordingFolder = fullfile(projectRoot, 'results', 'VEOS', a6_warm);
recordingName = 'rec1_041_warm';
sourceFile = fullfile(recordingFolder, [recordingName '.mat']);
convertedFile = fullfile(recordingFolder, [recordingName '_readable.mat']);
croppedFile = fullfile(recordingFolder, [recordingName '_cropped.mat']);

% Cold-start recordings use the _cold suffix. Other recordings go to warm.
startFolder = 'warm';
if endsWith(recordingName, '_cold', 'IgnoreCase', true)
    startFolder = 'cold';
end
plotFolder = fullfile(recordingFolder, startFolder);

if ~isfile(convertedFile)
    convert_veos_recording(sourceFile, convertedFile);
end

data = load(convertedFile, 'signals', 'channelDictionary');
channelDictionary = data.channelDictionary;

% Times are on the original ControlDesk recording clock.
start_s = 0;
maneuver_dur = 12.0;
assert(maneuver_dur > 0, 'Maneuver duration must be positive.');
stop_s = start_s + maneuver_dur;
tolerance_s = 1e-9;

recordingTime_s = seconds(data.signals.Properties.RowTimes);
keep = recordingTime_s >= start_s - tolerance_s & ...
       recordingTime_s <  stop_s  - tolerance_s;

signals = data.signals(keep, :);
assert(height(signals) >= 2, 'The selected interval contains too few samples.');

% Set the first retained sample to t = 0 before rebuilding the horizon.
signals.Properties.RowTimes = ...
    signals.Properties.RowTimes - signals.Properties.RowTimes(1);

horizon = ecu.veos_analysis.align_recorded_horizon(signals, channelDictionary);

save(croppedFile, 'signals', 'channelDictionary', 'horizon', '-v7.3');

ecu.veos_analysis.plot_veos_run(croppedFile, OutputDirectory=plotFolder);
ecu.veos_analysis.plot_collision_avoidance_paper(croppedFile, ...
    OutputStem=fullfile(plotFolder, 'veos_collision_avoidance_paper'));