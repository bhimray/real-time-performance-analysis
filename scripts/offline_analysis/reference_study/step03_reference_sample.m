% Step 3. Try one tighter reference solve for the sample saved in Step 2.
referenceProfile = "reference_mirror";

%% Read the sample and settings from the saved replay
studyFolder = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(fileparts(studyFolder)));
addpath(fullfile(projectRoot, 'src'));

replayFile = fullfile(studyFolder, 'replay.mat');
assert(isfile(replayFile), 'Run Step 2 first to create replay.mat.');
saved = load(replayFile, 'replay');
replay = saved.replay;
sample = replay.sample;
config = replay.config;
fprintf('Sample %d at %.9f s from %s\n', ...
    sample.Index, sample.Time_s, replay.recordingFile);

%% Load the compiled reference solver
solverFolder = fullfile(getenv('LOCALAPPDATA'), 'ECUControl', 'offline', referenceProfile);
solverJson = fullfile(solverFolder, 'ocp.json');
buildRecord = fullfile(solverFolder, 'offline_build.mat');
assert(isfile(solverJson) && isfile(buildRecord), ...
    ['Compile the reference solver first using this command:\n' ...
     'ecu.offline_analysis.create_solver(config, projectRoot, referenceProfile)']);
build = load(buildRecord, 'config');
assert(isequaln(orderfields(build.config), orderfields(config)), ...
    'The reference build settings differ from the settings saved with this sample.');

ecu.offline_analysis.setup_environment(projectRoot, config);
mexFolder = fullfile(solverFolder, 'mex_interface');
addpath(fullfile(solverFolder, 'c_generated_code'), mexFolder);
loadOptions = struct('json_file', solverJson, 'output_dir', mexFolder, ...
    'generate', false, 'build', false, ...
    'compile_mex_wrapper', false, 'compile_interface', false);
referenceSolver = AcadosOcpSolver([], loadOptions);

%% Solve once from the same recorded incoming guess as Step 2
reference = ecu.offline_analysis.reference_solve(sample, "warm", referenceSolver, config);
reference.Profile = referenceProfile;
reference.RecordingFile = replay.recordingFile;
reference.ReplayFile = replayFile;
reference.SolverBuildFolder = solverFolder;
fprintf('Reference status %g, SQP iterations %g\n', reference.Status, reference.Iterations);
fprintf('Largest final residual %.6g. Classification: %s\n', ...
    reference.MaxResidual, reference.ReferenceStatus);

%% Save the attempt, even if it did not meet the reference tolerances
outputFile = fullfile(studyFolder, 'reference.mat');
save(outputFile, 'reference');
fprintf('Saved %s\n', outputFile);
