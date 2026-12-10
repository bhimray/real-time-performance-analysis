%% Inputs
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
referenceFile = fullfile( ...
    dataRoot, ...
    "processing", ...
    "timing", ...
    "timing_reference.mat");
reference = ecu.s4.support.readArtifact(referenceFile);
measurementsFile = fullfile(dataRoot,"dataset","native_timing.mat");
saved = load(measurementsFile,'measurements','fingerprint');
measurements = saved.measurements;
fingerprint = saved.fingerprint;
outputFolder = fullfile(dataRoot,"processing","timing");

%% Normalize measured times only; no solver execution
timing = ecu.s4.processing.normalizeTiming(measurements,reference,fingerprint);
ecu.s4.support.saveArtifact(outputFolder,"normalized_timing",timing);
