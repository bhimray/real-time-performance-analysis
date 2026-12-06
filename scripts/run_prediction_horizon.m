% Run from any MATLAB working directory.
folder = fileparts(mfilename('fullpath'));
root = char(ecu.project.root());
recording = fullfile(ecu.io.legacyResults(string(root)), 'VEOS', 'rec1_024_readable.mat');
run = ecu.io.runDirectory("S3b", "prediction-horizon", Inputs=string(recording));
animate_prediction_horizon(recording, ...
    PlaybackSpeed = 1.0, ...
    VideoFile = fullfile(run, "figures", "prediction_horizon.mp4"), ...
    TimeWindow_s = [1.45 13.45]);

