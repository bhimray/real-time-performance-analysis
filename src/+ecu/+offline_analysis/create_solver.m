function solver = create_solver(config, projectRoot, profile, robustQpLimit, allowBuild, campaign)
%CREATE_SOLVER Load a matching desktop solver or build it if needed.
% Use "online" for replay, or "reference_mirror" / "reference_project"
% for reference solves. Pass 100 or 200 as the fourth argument to build
% a separate reference solver with HPIPM ROBUST mode and that QP limit.
% An existing solver handle can be passed directly
% to the replay functions without calling this function.

% With no arguments, prepare the replay solver from the saved SCALEXIO settings.
if nargin < 2 || isempty(projectRoot)
    packageFolder = fileparts(mfilename('fullpath'));
    projectRoot = fileparts(fileparts(fileparts(packageFolder)));
end

if nargin < 3
    profile = "online";
end
profile = string(profile);
assert(isscalar(profile) && ismember(profile, ...
    ["online", "reference_mirror", "reference_project", ...
     "test_timeout", "test_cost", "test_no_regularize"]), ...
    'Unknown solver profile.');
if nargin < 4
    robustQpLimit = [];
end
if ~isempty(robustQpLimit)
    assert(startsWith(profile, "reference_") && isscalar(robustQpLimit) && ...
        ismember(robustQpLimit, [100 200]), ...
        'A ROBUST QP limit of 100 or 200 requires a reference profile.');
end

if nargin < 5
    allowBuild = true; % Preserve existing callers; the cap-study runner passes false.
end
validateattributes(allowBuild,{'logical'},{'scalar'});

% Reuse named builds only when their solver settings, sources and toolchain match.
[found, projectFolder] = fileattrib(char(projectRoot));
assert(found && isscalar(projectFolder) && projectFolder.directory, ...
    'Project folder not found: %s', char(projectRoot));
projectRoot = projectFolder.Name;
if nargin < 1 || isempty(config)
    configFile = fullfile(projectRoot, 'buildSCALEXIO', 'build_manifest.json');
    assert(isfile(configFile), 'Saved SCALEXIO build settings not found: %s', configFile);
    manifest = jsondecode(fileread(configFile));
    config = manifest.config;
end
% Reject archived five-state manifests before loading or building a solver.
ecu.control.validate_config(config);
environment = ecu.offline_analysis.setup_environment(projectRoot, config);
buildConfig = config;
buildConfig.offline_profile = profile;
buildConfig.model_name = 'ecu_offline_nmpc';
if startsWith(profile, "test_")
    buildConfig.offline_test_variant = ecu.s3b.offline_tools.testVariant(erase(profile, "test_"));
    if profile == "test_cost"
        buildConfig.N = 1;
        buildConfig.cond_N = 1;
        buildConfig.We = zeros(size(config.We));
    end
end
if ~isempty(robustQpLimit)
    buildConfig.offline_robust_qp_limit = robustQpLimit;
end
folderName = char(profile);
if profile == "online"
    folderName = 'replay';
end
if ~isempty(robustQpLimit)
    folderName = sprintf('%s_robust_%d', folderName, robustQpLimit);
end
% BEGIN OPTIONAL FALLBACK CACHE
if isfield(config,'offline_reference_fallback')
    assert(startsWith(profile,"reference_") && isempty(robustQpLimit), ...
        'ecu:offline:FallbackProfile', 'A fallback route requires a reference profile without a legacy ROBUST suffix.');
    route = string(config.offline_reference_fallback);
    ecu.offline_analysis.apply_reference_fallback(struct(),route);
    assert(route ~= "baseline", 'ecu:offline:FallbackProfile', 'Omit the fallback field for baseline builds.');
    folderName = [folderName '_' char(route)];
% BEGIN OPTIONAL FALLBACK QP200 PATH
    if route == "funnel_robust_qp200"
        % MinGW dependency-file paths otherwise exceed the Windows path limit.
        folderName = [char(erase(profile,"reference_")) '_funnel_qp200'];
    end
% END OPTIONAL FALLBACK QP200 PATH
end
% END OPTIONAL FALLBACK CACHE
% S5 uses distinct MEX names and directories to preserve archived S3b builds.
if nargin >= 6
    assert(isequal(campaign, "s5"), 'Unsupported offline campaign.');
    folderName = ['s5_' folderName];
end
buildConfig.model_name = ['eo_' folderName];
buildSettings = ecu.offline_analysis.solver_build_settings(buildConfig,projectRoot,environment);

% A short local path avoids Windows compiler path-length limits.
buildFolder = fullfile(getenv('LOCALAPPDATA'), 'ECUControl', 'offline', folderName);
sourceFolder = fullfile(buildFolder, 'c_generated_code');
mexFolder = fullfile(buildFolder, 'mex_interface');
solverJson = fullfile(buildFolder, 'ocp.json');
buildRecord = fullfile(buildFolder, 'offline_build.mat');

if ~isfolder(buildFolder)
    assert(allowBuild,'ecu:offline:BuildRequired','No cached build folder; explicit build permission is required.');
    mkdir(buildFolder);
end
originalFolder = pwd;
restoreFolder = onCleanup(@() cd(originalFolder)); %#ok<NASGU>
cd(buildFolder);

% Reuse the compiled solver when the completed build is available.
reuseBuild = false;
reuseReason = "The build record or ocp.json is missing.";
if isfile(buildRecord) && isfile(solverJson)
    previousBuild = load(buildRecord);
    reuseReason = "The build record has no solver settings.";
    if isfield(previousBuild, 'buildSettings')
        [reuseBuild, reuseReason] = ecu.offline_analysis.solver_settings_match( ...
            previousBuild.buildSettings, buildSettings);
    end
end
if reuseBuild
    addpath(sourceFolder, mexFolder);
    loadOptions = struct('json_file', solverJson, 'output_dir', mexFolder, ...
        'generate', false, 'build', false, ...
        'compile_mex_wrapper', false, 'compile_interface', false);
    solver = AcadosOcpSolver([], loadOptions);
    fprintf('Reused dedicated offline solver: %s\n', buildFolder);
    return
end

assert(allowBuild,'ecu:offline:BuildRequired', ...
    'Cannot reuse the named solver: %s No build was started; explicitly enable AllowBuild to rebuild.', ...
    char(reuseReason));

% Build using the standard controller model. These starting values are for
% code generation. The replay supplies the recorded inputs before solving.
initial = ecu.control.controller_initialization(buildConfig);
ocp = ecu.control.ocp_nmpc_setup(buildConfig, initial.x0, ...
    initial.P(:, 1), initial.mu, sourceFolder);
ocp.simulink_opts.generate_simulink_block = 0;
ocp.solver_options.store_iterates = true;
ocp.solver_options.eval_residual_at_max_iter = true;

if startsWith(profile, "reference_")
    set_reference_options(ocp.solver_options, profile);
elseif startsWith(profile, "test_")
    ocp = ecu.s3b.offline_tools.applyTestVariant(ocp, buildConfig.offline_test_variant);
end
if ~isempty(robustQpLimit)
    ocp.solver_options.hpipm_mode = 'ROBUST';
    ocp.solver_options.qp_solver_iter_max = robustQpLimit;
end

% BEGIN OPTIONAL FALLBACK OPTIONS
if isfield(config,'offline_reference_fallback')
    ocp.solver_options = ecu.offline_analysis.apply_reference_fallback( ...
        ocp.solver_options, config.offline_reference_fallback);
end
% END OPTIONAL FALLBACK OPTIONS
% Windows may lock the old MEX files while this MATLAB session uses them.
[~, loadedMex] = inmem('-completenames');
loadedNames = string(loadedMex);
assert(~any(contains(loadedNames, ['_' buildConfig.model_name '.'])), ...
    'Restart MATLAB before rebuilding the loaded %s solver.', folderName);

% Mark an interrupted rebuild as incomplete.
if isfile(buildRecord)
    delete(buildRecord);
end
solver = AcadosOcpSolver(ocp, struct('output_dir', mexFolder));
save( ...
    buildRecord, ...
    'config', ...
    'buildConfig', ...
    'buildSettings', ...
    'environment');
fprintf('Built dedicated offline solver: %s\n', buildFolder);
end

function set_reference_options(options, profile)
% Reference solves use a different search method and tighter stopping checks.
options.hessian_approx = 'EXACT';
options.exact_hess_cost = 1;
options.exact_hess_dyn = 1;
options.exact_hess_constr = 1;
options.regularize_method = char(upper(erase(profile, "reference_")));
options.reg_epsilon = 1e-8;
options.globalization = 'MERIT_BACKTRACKING';
options.nlp_solver_max_iter = 500;

tolerance = 1e-10;
options.nlp_solver_tol_stat = tolerance;
options.nlp_solver_tol_eq = tolerance;
options.nlp_solver_tol_ineq = tolerance;
options.nlp_solver_tol_comp = tolerance;
end
