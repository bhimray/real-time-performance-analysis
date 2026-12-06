% Step 2. Replay the one recorded sample saved by Step 1.
% Uses the existing compiled replay solver in the named replay folder.

%% Load the selected sample
studyFolder = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(fileparts(studyFolder)));
addpath(fullfile(projectRoot, 'src'));

inputFile = fullfile(studyFolder, 'sample.mat');
assert(isfile(inputFile), 'Run Step 1 first to create sample.mat.');
saved = load(inputFile, 'sample', 'config', 'recordingFile', 'configFile');
sample = saved.sample;
config = saved.config;
fprintf('Replaying %s\nSample %d at %.9f s\n', ...
    saved.recordingFile, sample.Index, sample.Time_s);

%% Restore the recorded inputs and run one solve
selectedData = struct('Config', config, 'Records', sample);
ecu.offline_analysis.require_recorded_initialization(selectedData);

% Load the compiled solver without generating or building code.
solverFolder = fullfile(getenv('LOCALAPPDATA'), 'ECUControl', 'offline', 'replay');
solverJson = fullfile(solverFolder, 'ocp.json');
buildRecord = fullfile(solverFolder, 'offline_build.mat');
assert(isfile(solverJson) && isfile(buildRecord), ...
    'The compiled replay solver is missing. Prepare it with create_solver before Step 2.');
build = load(buildRecord, 'config');
assert(isequaln(orderfields(build.config), orderfields(config)), ...
    'The compiled replay solver settings differ from the sample settings. Rebuild it for this sample.');
ecu.offline_analysis.setup_environment(projectRoot, config);
mexFolder = fullfile(solverFolder, 'mex_interface');
addpath(fullfile(solverFolder, 'c_generated_code'), mexFolder);
loadOptions = struct('json_file', solverJson, 'output_dir', mexFolder, ...
    'generate', false, 'build', false, ...
    'compile_mex_wrapper', false, 'compile_interface', false);
offlineSolver = AcadosOcpSolver([], loadOptions);

iterationCap = 200;
setup = ecu.offline_analysis.replay_setup(offlineSolver, sample, config, iterationCap, "warm");
output = ecu.offline_analysis.solve_record(offlineSolver, config);

%% Compare the returned result and save it beside sample.mat
comparison = ecu.offline_analysis.compare_recorded(output, sample);
fprintf('Recorded status %g, SQP iterations %g\n', sample.RecordedStatus, sample.RecordedIterations);
fprintf('Replay   status %g, SQP iterations %g\n', output.Status, output.Iterations);
disp(comparison);

% Keep a copy of the source sample so changing sample.mat cannot change this result.
replay = saved;
replay.SolverBuildFolder = solverFolder;
replay.IterationCap = iterationCap;
replay.Setup = setup;
replay.Output = output;
replay.Comparison = comparison;
outputFile = fullfile(studyFolder, 'replay.mat');
save(outputFile, 'replay');
fprintf('Saved %s\n', outputFile);
