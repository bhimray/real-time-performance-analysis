%% Inputs (add this checkout's src/config first; see the acquisition guide)
dataRoot = fullfile(ecu.io.dataRoot(),"S4","F1");
acquisitionRoot = fullfile(dataRoot,"acquisition");
outputFolder = fullfile(dataRoot,"dataset","readable");
controllerDevice = "Platform_3"; % Verify the native MAT device identity on the lab pilot.

%% Prepare full readable data from existing verified MAT exports; no solver
preparationSummary = ecu.s4.preparation.prepareAcquisitions( ...
    acquisitionRoot, ...
    OutputFolder=outputFolder, ...
    ControllerDevice=controllerDevice);
