function settings = solver_build_settings(config, projectRoot, environment)
%SOLVER_BUILD_SETTINGS Record configuration, toolchain and generation sources.
% Cache-management helpers and runtime-only code do not generate the solver.
arguments
    config (1,1) struct
    projectRoot (1,1) string
    environment (1,1) struct
end
% Keep this list aligned with the symbolic OCP and its build-time helpers.
relativeFiles = [ ...
    "src/+ecu/+offline_analysis/create_solver.m"
    "src/+ecu/+control/simulink_options.m"
    "src/+ecu/+control/ocp_nmpc_setup.m"
    "src/+ecu/+control/controller_initialization.m"
    "src/+ecu/+control/feedforward.m"
    "src/+ecu/+control/constraint_expressions.m"
    "src/+ecu/+control/constraint_bounds.m"
    "src/+ecu/+control/validate_config.m"
    "src/+ecu/+control/parameter_layout.m"
    "src/+ecu/+model/vehicle_model.m"
    "src/+ecu/+model/vehicle_rhs.m"
    "dependencies/acados_v054_compat/render_file.m"
    "dependencies/acados_v054_compat/ocp_compile_interface.m"
    "dependencies/acados_v054_compat/templates/matlab_templates/make_mex.in.m"
];
if isfield(config, 'offline_profile') && startsWith(config.offline_profile, "test_")
    relativeFiles = [relativeFiles; ...
        "src/+ecu/+s3b/+offline_tools/applyTestVariant.m"; ...
        "src/+ecu/+s3b/+offline_tools/testVariant.m"];
end
if isfield(config,'offline_reference_fallback')
    relativeFiles(end+1,1) = "src/+ecu/+offline_analysis/apply_reference_fallback.m";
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
    'Format', "named_solver_settings_v2", ...
    'Configuration', config, ...
    'Environment', environment, ...
    'SourceFiles', relativeFiles, ...
    'SourceText', sourceText);
end
