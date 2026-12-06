% Step 6. Test HPIPM ROBUST on sample 46, using the saved MIRROR warm start.
studyFolder = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(fileparts(studyFolder)));
addpath(fullfile(projectRoot, 'src'));
referenceProfile = "reference_mirror";

%% Read the same problem, starting values and settings used in Step 3
baselineFile = fullfile(studyFolder, 'reference.mat');
assert(isfile(baselineFile), 'Step 6 needs reference.mat from Step 3.');
saved = load(baselineFile, 'reference');
baseline = saved.reference;
sample = baseline.Record;
config = baseline.Config;
assert(sample.Index == 46 && baseline.Initialization.Start == "warm", ...
    'Step 6 expects the saved MIRROR warm-start result for sample 46.');
assert(strcmp(baseline.SolverOptions.regularize_method, 'MIRROR') && ...
    strcmp(baseline.SolverOptions.hpipm_mode, 'BALANCE') && ...
    baseline.SolverOptions.qp_solver_iter_max == 100, ...
    'Expected a MIRROR baseline with BALANCE mode and a QP limit of 100.');

%% Try ROBUST with the original QP iteration limit
baselineSummary = summarize_qp_status(baseline);
comparison = [baselineSummary; run_trial(studyFolder, projectRoot, ...
    baseline, baselineFile, referenceProfile, 100, baselineSummary)];
disp(comparison);

%% Raise the limit only when more than 1% of ROBUST/100 QP statuses are nonzero
qpCount = comparison.QPsRecorded(end);
nonzeroCount = comparison.NonzeroQPStatuses(end);
if qpCount == 0
    warning('ROBUST/100 recorded no QP statuses. The 1%% rule cannot be evaluated.');
elseif 100 * nonzeroCount > qpCount
    % Save and display the first result before checking for the next build.
    fprintf('ROBUST/100 exceeded 1%%. Trying ROBUST/200 with the same recorded guess.\n');
    comparison = [comparison; run_trial(studyFolder, projectRoot, baseline, ...
        baselineFile, referenceProfile, 200, comparison)];
    disp(comparison);
else
    fprintf('ROBUST/100 did not exceed 1%%. ROBUST/200 was skipped.\n');
end

function row = run_trial(studyFolder, projectRoot, baseline, baselineFile, profile, qpLimit, comparison)
config = baseline.Config;
variant = sprintf('%s_robust_%d', profile, qpLimit);
solverFolder = fullfile(getenv('LOCALAPPDATA'), 'ECUControl', 'offline', variant);
solverJson = fullfile(solverFolder, 'ocp.json');
buildRecord = fullfile(solverFolder, 'offline_build.mat');
assert(isfile(solverJson) && isfile(buildRecord), ...
    ['Compile this solver separately, then run Step 6 again:\n' ...
     'ecu.offline_analysis.create_solver(config, projectRoot, "%s", %d)'], profile, qpLimit);

build = load(buildRecord, 'config');
assert(isequaln(orderfields(build.config), orderfields(config)), ...
    'The ROBUST build must use the settings saved with sample 46.');
description = jsondecode(fileread(solverJson));
expectedOptions = baseline.SolverOptions;
expectedOptions.hpipm_mode = 'ROBUST';
expectedOptions.qp_solver_iter_max = qpLimit;
assert(isequaln(orderfields(description.solver_options), orderfields(expectedOptions)), ...
    'The ROBUST build must match the baseline options apart from HPIPM mode and QP limit.');

ecu.offline_analysis.setup_environment(projectRoot, config);
mexFolder = fullfile(solverFolder, 'mex_interface');
addpath(fullfile(solverFolder, 'c_generated_code'), mexFolder);
loadOptions = struct('json_file', solverJson, 'output_dir', mexFolder, ...
    'generate', false, 'build', false, ...
    'compile_mex_wrapper', false, 'compile_interface', false);
solver = AcadosOcpSolver([], loadOptions);

% Restore the recorded starting values again for each independent attempt.
reference = ecu.offline_analysis.reference_solve(baseline.Record, "warm", solver, config);
reference.Profile = string(variant);
reference.RecordingFile = baseline.RecordingFile;
reference.SolverBuildFolder = solverFolder;
row = summarize_qp_status(reference);
comparison = [comparison; row];
outputFile = fullfile(studyFolder, sprintf('reference_robust_%d.mat', qpLimit));
save(outputFile, 'reference', 'comparison', 'baselineFile');
fprintf('Saved %s\n', outputFile);
end

function row = summarize_qp_status(reference)
% Column 1 is the SQP iteration. Iteration 0 has no QP solve.
% Column 6 is the inner QP status. Count all nonzero statuses.
stats = reference.Statistics;
qpRows = stats(:, 1) > 0 & stats(:, 1) <= reference.Iterations;
statuses = stats(qpRows, 6);
qpCount = numel(statuses);
nonzeroCount = nnz(statuses ~= 0);
nonzeroPercent = 100 * nonzeroCount / qpCount;

options = reference.SolverOptions;
row = table(string(options.hpipm_mode), options.qp_solver_iter_max, qpCount, ...
    nonzeroCount, nonzeroPercent, reference.Status, reference.Iterations, ...
    reference.MaxResidual, reference.ReferenceStatus, ...
    'VariableNames', {'HPIPMMode', 'QPLimit', 'QPsRecorded', 'NonzeroQPStatuses', ...
    'NonzeroQPPercent', 'SolverStatus', 'SQPIterations', 'FinalMaxResidual', 'Classification'});
end
