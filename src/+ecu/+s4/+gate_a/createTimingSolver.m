function solver = createTimingSolver(config, options)
%CREATETIMINGSOLVER Isolated fixed-effort Gate A solver.
% Never alters ordinary controller caches.

arguments
    config (1,1) struct
    options.AllowBuild (1,1) logical = false
    options.TargetInterface (1,1) logical = false
    options.Variant (1,1) string {mustBeMember(options.Variant, ...
        ["legacy","full_iterates","no_iterates"])} = "legacy"
end

%% 1. Setup environment

projectRoot = ecu.project.root();

environment = ecu.offline_analysis.setup_environment( ...
    projectRoot, config);

%% 2. Configure dedicated timing solver

config.model_name = 'eo_gate_timing';

if options.TargetInterface
    config.model_name = 'eo_gate_timing_target';
end

if options.Variant ~= "legacy"
    variantInfo = ecu.s4.gate_a.solverVariantInfo(options.Variant, ...
        TargetInterface=options.TargetInterface);
    config.model_name = char(variantInfo.ModelName);
end
storeIterates = options.Variant ~= "no_iterates";

%% 3. Resolve build directories

folder = fullfile( ...
    fileparts(ecu.project.root()), ...
    'ECUControl', ...
    'offline', ...
    char(config.model_name));

source = fullfile(folder, 'c_generated_code');
interface = fullfile(folder, 'mex_interface');
recordFile = fullfile(folder, 'offline_build.mat');

%% 4. Record build settings

settings = ecu.offline_analysis.solver_build_settings( ...
    config, projectRoot, environment);

settings.TimingFactorySource = string( ...
    fileread(mfilename('fullpath') + ".m"));



settings.GateTiming = struct( ...
    'Tolerance', 1e-20, ...
    'MinimumStepNorm', 0, ...
    'MaximumIterations', 200, ...
    'StoredIterates', storeIterates, ...
    'EvaluateResidualAtMaxIter', true, ...
    'TargetInterface', options.TargetInterface, ...
    'Variant', options.Variant);

templateFolder = fullfile(projectRoot,'dependencies','acados_v054_compat', ...
    'templates','matlab_templates');
settings.GateTemplateSource = string(fileread(fullfile(templateFolder,'acados_solver_sfun.in.c')));
settings.GateSFunctionBuildSource = string(fileread(fullfile(templateFolder,'make_sfun.in.m')));
settings.GateCapPatchSource = string(fileread(fullfile(fileparts(mfilename('fullpath')),'patchCap.m')));

%% 5. Reuse existing solver if build settings match

if isfile(recordFile) && ...
        isfile(fullfile(folder, 'ocp.json'))

    saved = load(recordFile, 'buildSettings');

    if isequaln(saved.buildSettings, settings)

        addpath(source, interface);

        loadOptions = struct( ...
            'json_file', fullfile(folder, 'ocp.json'), ...
            'output_dir', interface, ...
            'generate', false, ...
            'build', false, ...
            'compile_mex_wrapper', false, ...
            'compile_interface', false);

        solver = AcadosOcpSolver([], loadOptions);

        fprintf('Reusing Gate A timing solver:\n%s\n', folder);

        return
    end
end

%% 6. Check build permission

assert(options.AllowBuild, ...
    'ecu:s4:TimingBuild', ...
    'No matching Gate A timing cache. Building was not enabled.');

if ~isfolder(folder)
    mkdir(folder);
end

previous = pwd;
cleanup = onCleanup(@() cd(previous));

cd(folder);

%% 7. Create OCP from existing controller configuration

initial = ecu.control.controller_initialization(config);

ocp = ecu.control.ocp_nmpc_setup( ...
    config, ...
    initial.x0, ...
    initial.P(:,1), ...
    initial.mu, ...
    source);

%% 8. Resolve acados installation

if isfield(environment, 'acados_install_root')

    acadosInstall = environment.acados_install_root;

else

    acadosInstall = environment.acados_root;

end

includePath = fullfile(acadosInstall, 'include');
libraryPath = fullfile(acadosInstall, 'lib');

assert(isfolder(includePath), ...
    'ecu:s4:TimingInclude', ...
    'Missing acados include directory: %s', includePath);

requiredLibraries = fullfile(libraryPath, ...
    ["acados.lib", "hpipm.lib", "blasfeo.lib"]);

assert(all(isfile(requiredLibraries)), ...
    'ecu:s4:TimingLibraries', ...
    'Missing Windows acados libraries in: %s', libraryPath);

ocp.code_gen_opts.acados_include_path = char(includePath);
ocp.code_gen_opts.acados_lib_path = char(libraryPath);

%% 9. Apply Gate A fixed-effort solver settings

ocp.solver_options.nlp_solver_max_iter = 200;

names = [ ...
    "nlp_solver_tol_stat", ...
    "nlp_solver_tol_eq", ...
    "nlp_solver_tol_ineq", ...
    "nlp_solver_tol_comp"];

for name = names
    ocp.solver_options.(name) = 1e-20;
end

ocp.solver_options.nlp_solver_tol_min_step_norm = 0;

ocp.solver_options.store_iterates = storeIterates;

ocp.solver_options.eval_residual_at_max_iter = true;

%% 10. Configure optional Simulink interface

ocp.simulink_opts.generate_simulink_block = ...
    double(options.TargetInterface);

if options.TargetInterface

    inputNames = [ ...
        "reset_solver", ...
        "x_init", ...
        "u_init", ...
        "pi_init", ...
        "slacks_init"];

    for name = inputNames
        ocp.simulink_opts.inputs.(name) = 1;
    end

    outputNames = [ ...
        "utraj", ...
        "xtraj", ...
        "pi_all", ...
        "slack_values"];

    for name = outputNames
        ocp.simulink_opts.outputs.(name) = 1;
    end

end

%% 11. Generate and compile timing solver

fprintf('\nBuilding Gate A timing solver\n');
fprintf('Model:       %s\n', config.model_name);
fprintf('Output:      %s\n', folder);
fprintf('Libraries:   %s\n', libraryPath);
fprintf('Includes:    %s\n', includePath);
fprintf('Max SQP:     %d\n', 200);
fprintf('Tolerance:   %.1e\n', 1e-20);

solver = AcadosOcpSolver( ...
    ocp, ...
    struct('output_dir', interface));


%% 12. Save build provenance

buildSettings = settings;

save( ...
    recordFile, ...
    'config', ...
    'buildSettings', ...
    'environment');

fprintf('\nGate A timing solver created successfully.\n');
fprintf('Build record: %s\n', recordFile);

end