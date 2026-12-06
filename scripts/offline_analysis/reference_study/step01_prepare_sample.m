% Step 1. Save all recorded solves or select nonzero-status diagnostic events.
studyFolder = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(fileparts(studyFolder)));
addpath(fullfile(projectRoot, 'src'));

veosFolder = fullfile(projectRoot, 'results', 'VEOS', 'a6/');
allSamples = true; % Set false to use the original nonzero-status workflow.
outputFolder = fullfile(veosFolder, 'S3B');
if allSamples
    outputFolder = fullfile(outputFolder, 'all_samples');
end
% recordings = [
%     "rec1_030_cold_readable.mat"
%     "rec1_032_cold_readable.mat"
%     "rec1_033_cold_readable.mat"
%     "rec1_034_cold_readable.mat"
%     "rec1_035_cold_readable.mat"
%     "rec1_036_cold_readable.mat"
%     "rec1_037_warm_readable.mat"
%     "rec1_038_warm_readable.mat"
%     "rec1_039_warm_readable.mat"
%     "rec1_040_warm_readable.mat"
%     "rec1_031_warm_readable.mat"
%     ];
recordings = [
              "rec1_042_cold_readable.mat"
              "rec1_041_warm_readable.mat"
            ];
timeWindow_s = [0 12]; % Diagnostic window.
if allSamples
    timeWindow_s = [-Inf Inf]; % Whole readable recording, including successful solves.
end

for recording = recordings.'
    assert(isfile(fullfile(veosFolder, recording)), 'Missing readable recording: %s', recording);
end
if ~isfolder(outputFolder)
    mkdir(outputFolder);
end
for recording = recordings.'
    prepare_samples(fullfile(veosFolder, recording), outputFolder, timeWindow_s, allSamples);
end


%% prepare sample for given Time window
function prepare_samples(readableFile, outputFolder, timeWindow_s, allSamples)
loaded = load(readableFile, 'signals', 'channelDictionary', 'recordMetadata', 'horizon');
rawFile = string(loaded.recordMetadata.SourceFile);
[~, rawName] = fileparts(rawFile);
parts = regexpi(char(rawName), '^rec1_(\d+)_(cold|warm)$', 'tokens', 'once');
assert(~isempty(parts), 'expected a raw recording name like rec1_027_cold: %s', rawName);
runNumber = str2double(parts{1});
startMode = lower(string(parts{2}));
signals = loaded.signals;
dictionary = loaded.channelDictionary;

% The VEOS converter already identifies the solver-update rows. The
% ControlDesk clock repeats the same status between controller solves.
signalTime_s = seconds(signals.Properties.RowTimes);
rows = match_clock_rows(loaded.horizon.Time_s(:), signalTime_s, 'readable recording');
time_s = signalTime_s(rows);
status = double(signals.solver_status(rows));
assert(isequaln(status, double(loaded.horizon.SolverStatus(:))), ...
    'Solver status differs between the horizon and its recording row.');

% Keep the row number on the original solver-status clock for traceability.
statusChannel = dictionary.SignalName == "solver_status";
assert(nnz(statusChannel) == 1, 'expected one recorded solver status channel.');
clock = dictionary.XIndex(statusChannel);
rawRows = match_clock_rows(time_s, loaded.recordMetadata.X(clock).Data(:), 'native status clock');
if isfield(loaded.recordMetadata, 'Maneuver')
    rawRows = rawRows + loaded.recordMetadata.Maneuver.TimeBaseFirstSourceRow(clock) - 1;
end

withinWindow = time_s >= timeWindow_s(1) & time_s <= timeWindow_s(2);
selected = withinWindow;
if ~allSamples
    selected = selected & isfinite(status) & status ~= 0;
end
eventTable = table(find(selected), rawRows(selected), time_s(selected), status(selected), ...
    status_reason(status(selected)), double(signals.solver_sqp_iterations(rows(selected))), ...
    'VariableNames', {'SolveIndex', 'RawClockRow', 'Time_s', 'SolverStatus', 'Reason', 'SQPIterations'});
statusInWindow = status(withinWindow & isfinite(status));
codes = unique(statusInWindow);
statusCounts = table(codes, status_reason(codes), arrayfun(@(code) nnz(statusInWindow == code), codes), ...
    'VariableNames', {'SolverStatus', 'Reason', 'Count'});

% Preserve all same-clock channels, including the recorded starting guesses.
channelDictionary = dictionary(dictionary.XIndex == clock, :);
samples = signals(rows(selected), cellstr(channelDictionary.SignalName));
initializationCounts = count_initialization_channels(channelDictionary);

fprintf('\n%s | %d solver updates in window | %d selected | %d nonzero statuses | %d missing statuses\n', ...
    rawName, nnz(withinWindow), height(eventTable), nnz(isfinite(statusInWindow) & statusInWindow ~= 0), ...
    nnz(withinWindow & ~isfinite(status)));
disp(statusCounts);
disp(eventTable);
fprintf('Recorded incoming initialization channels\n');
disp(initializationCounts);

outputFile = fullfile(outputFolder, sprintf('samples_%d_%s.mat', runNumber, startMode));
save(outputFile, 'samples', 'eventTable', 'statusCounts', 'channelDictionary', ...
    'initializationCounts', 'rawFile', 'readableFile', 'runNumber', 'startMode', 'timeWindow_s', 'allSamples');
fprintf('Saved %s\n', outputFile);
end

function rows = match_clock_rows(time_s, clock_s, clockName)
% A duration-to-seconds round trip can differ by a few floating-point bits.
assert(~isempty(time_s) && ~isempty(clock_s), 'No timestamps on the %s.', clockName);
tolerance_s = 16 * eps(max([1; abs(time_s); abs(clock_s)]));
assert(all(diff(clock_s) > 2 * tolerance_s), ...
    'Timestamps are not distinct on the %s.', clockName);
[found, rows] = ismembertol(time_s, clock_s, tolerance_s, 'DataScale', 1);
assert(all(found) && all(diff(rows) > 0), ...
    'Solver timestamps do not map to unique, ordered rows on the %s.', clockName);
end

function counts = count_initialization_channels(dictionary)
names = ["x"; "u"; "pi"; "lam"; "sl"; "su"];
expected_size = [205; 120; 200; 1050; 200; 200];
found = zeros(size(expected_size));
found(1) = nnz(startsWith(dictionary.OriginalName, "solverInputs.x_init["));
found(2) = nnz(startsWith(dictionary.OriginalName, "solverInputs.u_init["));
for k = 1:height(dictionary)
    field = ecu.scalexio_analysis.initialization_channel(dictionary.OriginalName(k), ...
        dictionary.OriginalPath(k));
    isField = names + "_before_solve" == field;
    found(isField) = found(isField) + 1;
end
counts = table(names, found, expected_size, 'VariableNames', {'Field', 'LoggedChannels', 'expected_Channels'});
end

function reason = status_reason(status)
reason = repmat("Unmapped status", size(status));
reason(status == 0) = "Converged";
reason(status == 2) = "Iteration limit";
reason(status == 3) = "Minimum step";
reason(status == 4) = "QP failure";
reason(status == 7) = "Timeout";
reason(ismember(status, [1 6 8 9])) = "Numerical failure";
end
