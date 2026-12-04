project = matlab.project.currentProject;
root = project.RootFolder;
addpath(fullfile(root,"src"));
recordingFolder = fullfile(root, "results", "SCALEXIO");
recordingName = "rec1_012";
file = fullfile(recordingFolder, recordingName + "_readable.mat");

% Cold-start recordings use the _cold suffix. Other recordings go to warm.
startFolder = "warm";
if endsWith(recordingName, "_cold", 'IgnoreCase', true)
    startFolder = "cold";
end
plotFolder = fullfile(recordingFolder, startFolder);

figures = ecu.scalexio_analysis.plot_scalexio_run(file, ...
    SnapshotTimes_s=[1.9 2.8 3.60 16 16.50], OutputDirectory=plotFolder);