%% Inputs: explicitly select instrumentation before building
variant = "no_iterates";  % "full_iterates" or "no_iterates"
allowBuild = true;
compileSFunction = true;
prepareLinuxRegistration = true;

dataRoot = fullfile(ecu.io.dataRoot(), "S4", "F1");
library = ecu.s4.support.readArtifact(fullfile( ...
    dataRoot, "gate_a", "library", "gate_a_library.mat"));
assert(~isempty(library.Library), 'Gate A library is empty.');
config = library.Library{1}.Config;

%% One build objective; no model switching, simulation or deployment
[gateSolver, gateBuild] = ecu.s4.gate_a.buildSolverVariant(config, ...
    Variant=variant, ...
    AllowBuild=allowBuild, ...
    CompileSFunction=compileSFunction, ...
    PrepareLinuxRegistration=prepareLinuxRegistration);
