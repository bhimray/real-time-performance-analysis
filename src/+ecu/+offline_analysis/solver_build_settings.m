function settings = solver_build_settings(config, projectRoot, environment)
%SOLVER_BUILD_SETTINGS Describe a named solver build without computing a hash.
arguments
    config (1,1) struct
    projectRoot (1,1) string
    environment (1,1) struct
end
% Keep this list aligned with the symbolic OCP and its build-time helpers.
relativeFiles = [ ...
    "src/+ecu/+offline_analysis/create_solver.m"
    "src/+ecu/+offline_analysis/solver_build_settings.m"
    "src/+ecu/+control/simulink_options.m"
    "src/+ecu/+control/ocp_nmpc_setup.m"
    "src/+ecu/+control/controller_initialization.m"
    "src/+ecu/+control/initial_guess.m"
    "src/+ecu/+control/feedforward.m"
    "src/+ecu/+control/constraint_expressions.m"
    "src/+ecu/+control/constraint_bounds.m"
    "src/+ecu/+control/validate_config.m"
    "src/+ecu/+control/parameter_layout.m"
    "src/+ecu/+s3b/+offline_tools/applyTestVariant.m"
    "src/+ecu/+s3b/+offline_tools/testVariant.m"
];
sourceFolders = ["src/+ecu/+model", "dependencies/acados_v054_compat"];
for folder = sourceFolders
    files = dir(fullfile(projectRoot,folder,'*.m'));
    relativeFiles = [relativeFiles; folder + "/" + string({files.name}).']; %#ok<AGROW>
end
relativeFiles = sort(unique(relativeFiles));
sourceText = strings(size(relativeFiles));
for index = 1:numel(relativeFiles)
    sourceText(index) = string(fileread(fullfile(projectRoot,relativeFiles(index))));
end
% Probe timestamps change on every call; they do not describe the toolchain.
if isfield(environment.compiler,'checked_utc')
    environment.compiler = rmfield(environment.compiler,'checked_utc');
end
settings = struct( ...
    'Format', "named_solver_settings_v1", ...
    'Configuration', config, ...
    'Environment', environment, ...
    'SourceFiles', relativeFiles, ...
    'SourceText', sourceText);
end
