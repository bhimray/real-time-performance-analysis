function run = plot_veos_results(options)
%PLOT_VEOS_RESULTS Export driving-interval figures from an explicit readable MAT.
arguments
    options.ReadableFile (1,1) string
end
assert(isfile(options.ReadableFile), 'Pass an existing readable VEOS MAT file.');
% Plot only the driving interval from the VEOS recording.
projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(projectRoot, 'scripts'), ...
        fullfile(projectRoot, 'src'), ...
        fullfile(projectRoot, 'config'));

[~, recordingName] = fileparts(options.ReadableFile);
recordingName = string(recordingName);
run = ecu.io.runDirectory("S3b", "veos-driving-plots", Inputs=options.ReadableFile);
convertedFile = options.ReadableFile;
croppedFile = fullfile(run, "processed", recordingName + "_cropped.mat");
plotFolder = fullfile(run, "figures");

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
end
