% Step 5. Compare PROJECT against the saved MIRROR run on sample 46.
studyFolder = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(fileparts(studyFolder)));
addpath(fullfile(projectRoot, 'src'));

%% Check that both attempts use the same recorded problem and warm guess
replayFile = fullfile(studyFolder, 'replay.mat');
mirrorFile = fullfile(studyFolder, 'reference.mat');
assert(isfile(replayFile) && isfile(mirrorFile), ...
    'Step 5 needs replay.mat from Step 2 and reference.mat from Step 3.');
saved = load(replayFile, 'replay');
replay = saved.replay;
saved = load(mirrorFile, 'reference');
mirror = saved.reference;

sample = replay.sample;
config = replay.config;
assert(sample.Index == 46, 'Step 5 expects sample 46 in replay.mat.');
assert(isequaln(sample, mirror.Record) && isequaln(config, mirror.Config) && ...
    strcmp(replay.recordingFile, mirror.RecordingFile) && mirror.Initialization.Start == "warm", ...
    'The saved MIRROR run must use the same sample, settings and recorded warm guess.');

%% Load the compiled PROJECT solver and check its settings
solverFolder = fullfile(getenv('LOCALAPPDATA'), 'ECUControl', 'offline', 'reference_project');
solverJson = fullfile(solverFolder, 'ocp.json');
buildRecord = fullfile(solverFolder, 'offline_build.mat');
assert(isfile(solverJson) && isfile(buildRecord), ...
    'Prepare the PROJECT build with ecu.offline_analysis.create_solver([], [], "reference_project").');
build = load(buildRecord, 'config');
assert(isequaln(orderfields(build.config), orderfields(config)), ...
    'The PROJECT build must use the controller settings saved with sample 46.');

description = jsondecode(fileread(solverJson));
projectOptions = description.solver_options;
mirrorOptions = mirror.SolverOptions;
assert(strcmp(projectOptions.regularize_method, 'PROJECT') && ...
    strcmp(mirrorOptions.regularize_method, 'MIRROR'), ...
    'Expected a PROJECT build and a saved MIRROR run.');
assert(projectOptions.qp_solver_iter_max == 100 && mirrorOptions.qp_solver_iter_max == 100, ...
    'Both reference solvers must use a QP iteration limit of 100.');
assert(isequaln(orderfields(rmfield(projectOptions, 'regularize_method')), ...
    orderfields(rmfield(mirrorOptions, 'regularize_method'))), ...
    'The reference solver options must match apart from MIRROR versus PROJECT.');

ecu.offline_analysis.setup_environment(projectRoot, config);
mexFolder = fullfile(solverFolder, 'mex_interface');
addpath(fullfile(solverFolder, 'c_generated_code'), mexFolder);
loadOptions = struct('json_file', solverJson, 'output_dir', mexFolder, ...
    'generate', false, 'build', false, ...
    'compile_mex_wrapper', false, 'compile_interface', false);
projectSolver = AcadosOcpSolver([], loadOptions);

%% Run PROJECT once and print the comparison
reference = ecu.offline_analysis.reference_solve(sample, "warm", projectSolver, config);
comparison = [summarize_reference(mirror, "MIRROR"); summarize_reference(reference, "PROJECT")];
fprintf('Reference comparison for sample %d at %.9f s\n', sample.Index, sample.Time_s);
disp(comparison);

%% Save the PROJECT attempt separately from the original MIRROR result
reference.Profile = "reference_project";
reference.RecordingFile = replay.recordingFile;
reference.ReplayFile = replayFile;
reference.SolverBuildFolder = solverFolder;
outputFile = fullfile(studyFolder, 'reference_project.mat');
save(outputFile, 'reference', 'comparison', 'mirrorFile');
fprintf('Saved %s\n', outputFile);

function row = summarize_reference(result, method)
% Statistics columns 6 and 7 contain the QP status and iteration count.
% Iteration zero is the initial guess, before any QP has been solved.
stats = result.Statistics;
qpRows = stats(:, 1) > 0 & stats(:, 1) <= result.Iterations;
qpLimit = result.SolverOptions.qp_solver_iter_max;
qpLimitHits = nnz(stats(qpRows, 6) == 2 & stats(qpRows, 7) >= qpLimit);
row = table(method, result.ReferenceStatus, result.Status, result.Iterations, ...
    result.MaxResidual, result.FinalResiduals(1), qpLimit, nnz(qpRows), qpLimitHits, ...
    'VariableNames', {'Method', 'Classification', 'SolverStatus', 'SQPIterations', ...
    'FinalMaxResidual', 'FinalStationarity', 'QPLimit', 'QPsRecorded', 'QPLimitHits'});
end
