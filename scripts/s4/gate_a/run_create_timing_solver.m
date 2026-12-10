%% Inputs
dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
prepared = ecu.s4.support.readArtifact(fullfile(dataRoot,"dataset","prepared_dataset.mat"));
config = prepared.Selections{1}.Config;
allowBuild = false;
targetInterface = false; % True generates the optional target interface; verify before target compilation.

%% Create/reuse an isolated handle; no solve is performed here
solver = ecu.s4.gate_a.createTimingSolver( ...
    config, ...
    AllowBuild=allowBuild, ...
    TargetInterface=targetInterface);
