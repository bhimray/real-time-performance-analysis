% Run this script from any MATLAB working folder.
% Edit these settings only; plotting and channel lookup are in the function.
root = fileparts(fileparts(fileparts(mfilename("fullpath"))));
addpath(fullfile(root,"src"));
sourceFile = fullfile(ecu.io.legacyResults(string(root)),'SCALEXIO','rec1_012.mat');
addpath(fileparts(mfilename('fullpath')));

groups = ["timing","counters","solver","motion"];
timeRange_s = [-Inf Inf]; % Full recording. Example: [1 6] for the timing spikes.
controllerPeriod_s = NaN; % Enter the CONFIGURED period, e.g. 0.05, when confirmed.

analysis = ecu.scalexio_analysis.analyze_scalexio_realtime(sourceFile, ...
    Groups=groups, TimeRange_s=timeRange_s, ...
    ControllerPeriod_s=controllerPeriod_s);

% Returned native data: analysis.Signals.task, .runnable, .solver, .qp, etc.
% Each signal has .t (seconds), .y (original units), and .YIndex.
% analysis.Summary              Sample-based timing statistics in milliseconds.
% analysis.OverrunIntervals     Observed time intervals with overrun increases.
% analysis.Figures              Figure handles; zoom/pan is linked across figures.
% Optional manual export:
% exportgraphics(analysis.Figures(1),'execution_timing.png','Resolution',180);
