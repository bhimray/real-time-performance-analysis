%RUN_SCALEXIO_OFFLINE_ANALYSIS All-sample full incoming warm replay of rec1_013.
% Run this entire script. No file/config/solver variables are needed beforehand.
% First run compiles a dedicated desktop solver. Later runs reuse its build.

projectRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(projectRoot,'src'), fullfile(projectRoot,'config'), ...
    fullfile(projectRoot,'scripts','offline_analysis'));

%% Recording and analysis selections (edit these for another experiment)
file = fullfile(ecu.io.legacyResults(string(projectRoot)),'SCALEXIO', ...
    'rec1_013_readable','record_readable.mat');
iterationCaps = 200;
starts = "warm"; % "warm", "cold"
assert(isfile(file),'Readable recording not found: %s',file);

%% Load the archived SCALEXIO configuration and prepare an offline solver
configFile = fullfile(projectRoot,'buildSCALEXIO','build_manifest.json');
manifest = jsondecode(fileread(configFile));
config = manifest.config;
assert(config.nx==5,'This entry script supports the five-state controller.');
fprintf('Recording: %s\nConfiguration: %s\n',file,configFile);
fprintf('Slack penalties: linear %.9g, quadratic %.9g\n', ...
    config.slack_linear,config.slack_quadratic);

data = ecu.offline_analysis.import_data(file,config);
% Require real incoming values; never silently substitute zero duals/slacks.
ecu.offline_analysis.require_recorded_initialization(data);
% Use the new recording's actual sample count, not the old run's fixed count.
sampleIndices = 1:numel(data.Records);
offlineSolver = ecu.offline_analysis.create_solver(config,projectRoot);

%% Replay all samples with recorded incoming X/U/pi/lam/sl/su
results = run_offline_analysis( ...
    data, ...
    offlineSolver, ...
    SampleIndices=sampleIndices, ...
    Caps=iterationCaps, ...
    Starts=starts);
results.ConfigSourceFile = string(configFile);
results.RecordedInitializationEnforced = true;
results.Initialization = "All-sample warm replay requires recorded incoming X/U/pi/lam/sl/su. No returned values substituted or temporal shift; per-trial failures remain in Error.";
results.OutputDirectory = ecu.offline_analysis.save_results( ...
    results, ...
    fullfile(ecu.io.dataRoot(string(projectRoot)), "S3b", "scalexio-replay") ...
    );

%% Plot one selected experiment; all experiments remain in results.Summary
figures = plot_offline_analysis( ...
    results, ...
    SampleIndex=sampleIndices(1), ...
    Cap=iterationCaps(end), ...
    Start=starts(1) ...
    );
disp(results.Summary);
fprintf('Saved results: %s\n',results.OutputDirectory);
