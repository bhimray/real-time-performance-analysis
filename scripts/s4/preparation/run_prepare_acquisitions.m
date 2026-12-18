%% Inputs (run startup_project first)
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
recordingFolder = fullfile(dataRoot, "MeasurementData");
sourceLayout = "measurement_data"; % Recursively read training/calibration and warm/cold.
outputFolder = fullfile(dataRoot, "dataset", "readable");
controllerDevice = "Platform_3";

%% Prepare full readable recordings; no solver execution
% The channel decoder must support the recorded model before preparation succeeds.
preparationSummary = ecu.s4.preparation.prepareAcquisitions( ...
    recordingFolder, ...
    SourceLayout=sourceLayout, ...
    OutputFolder=outputFolder, ...
    ControllerDevice=controllerDevice);
