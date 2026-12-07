project = matlab.project.currentProject;
root = project.RootFolder;
addpath(fullfile(root,"src"));
recordingFolder = fullfile(ecu.io.legacyResults(string(root)), "SCALEXIO");
recordingName = "rec1_012";
file = fullfile(recordingFolder, recordingName + "_readable.mat");

plotFolder = fullfile(ecu.io.runDirectory("S3b","scalexio-recording-plots"),"figures");

%%please comment which plot it will plots here
figures = ecu.scalexio_analysis.plot_scalexio_run(file, ...
    SnapshotTimes_s=[1.9 2.8 3.60 16 16.50], OutputDirectory=plotFolder);