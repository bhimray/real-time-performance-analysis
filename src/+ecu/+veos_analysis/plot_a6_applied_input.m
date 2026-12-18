function [fig, axesList] = plot_a6_applied_input(recordingFile, options)
%PLOT_A6_APPLIED_INPUT Compare the recorded command with A6 solver diagnostics.
% All panels use the readable file's time origin. Solver durations are plotted
% at their recorded update timestamps, with no shift or inferred start time.
arguments
    recordingFile (1,1) string
    options.TimeWindow_s double {mustBeFinite} = []
    options.ControllerPeriod_s (1,1) double {mustBePositive, mustBeFinite} = 0.05
    options.Visible (1,1) string {mustBeMember(options.Visible, ["on", "off"])} = "on"
end

assert(isfile(recordingFile), 'Readable recording not found: %s', recordingFile);
data = load(recordingFile, 'signals', 'channelDictionary', 'horizon');
assert(all(isfield(data, {'signals', 'channelDictionary', 'horizon'})), ...
    'Expected a readable VEOS MAT file with signals, channelDictionary, and horizon.');
signals = data.signals;
dictionary = data.channelDictionary;
time_s = seconds(signals.Properties.RowTimes);

% Resolve these channels from the raw dictionary, including on readable
% files where the converter left the command columns under "other_".
commandNames = "In1[" + string(0:2) + "]";
applied = signals{:, channel_names(dictionary, "/command_u0", commandNames)};
planUsable = signals{:, channel_names(dictionary, "/planUsable", "In1")};
shiftSteps = signals{:, channel_names(dictionary, "/shiftSteps", "In1")};

solveTime_s = data.horizon.Time_s(:);
assert(~isempty(time_s) && ~isempty(solveTime_s), 'The recording has no solver updates.');
tolerance_s = 16 * eps(max([1; abs(time_s); abs(solveTime_s)]));
assert(all(diff(time_s) > 2 * tolerance_s), 'Readable timestamps are too close to match uniquely.');
[found, rows] = ismembertol(solveTime_s, time_s, tolerance_s, 'DataScale', 1);
assert(all(found) && all(diff(rows) > 0), ...
    'Recorded solver timestamps must match unique, ordered readable rows.');
status = double(signals.solver_status(rows));
assert(isequaln(status, double(data.horizon.SolverStatus(:))), ...
    'Solver status differs between the horizon and its recorded row.');
solveDuration_ms = 1000 * signals.solver_time_s(rows);
nonzero = isfinite(status) & status ~= 0;

window = options.TimeWindow_s;
if isempty(window)
    window = [time_s(1), time_s(end)];
end
validateattributes(window, {'double'}, {'row', 'numel', 2, 'increasing'});
assert(any(solveTime_s >= window(1) & solveTime_s <= window(2)), ...
    'The selected time window contains no solver updates.');

[~, recordingName] = fileparts(recordingFile);
fig = figure('Name', 'VEOS A6 applied input and solver timing', ...
    'Color', 'white', 'Visible', options.Visible, 'Position', [80 80 1250 900]);
layout = tiledlayout(fig, 7, 1, 'TileSpacing', 'compact', 'Padding', 'compact');
title(layout, recordingName + " | applied command and solver timing", 'Interpreter', 'none');
axesList = gobjects(7, 1);
for k = 1:numel(axesList)
    axesList(k) = nexttile(layout);
    grid(axesList(k), 'on');
    hold(axesList(k), 'on');
end

labels = ["Longitudinal force [N]", "Lateral force [N]", "Yaw moment [N m]"];
for k = 1:3
    recorded = isfinite(applied(:, k));
    stairs(axesList(k), time_s(recorded), applied(recorded, k), 'LineWidth', 1.2);
    ylabel(axesList(k), labels(k));
end

stairs(axesList(4), solveTime_s, status, 'LineWidth', 1.1);
plot(axesList(4), solveTime_s(nonzero), status(nonzero), 'ro', 'MarkerSize', 5);
ylabel(axesList(4), 'Solver status');

stem(axesList(5), solveTime_s, solveDuration_ms, 'Marker', '.', 'LineWidth', 0.8);
plot(axesList(5), solveTime_s(nonzero), solveDuration_ms(nonzero), 'ro', 'MarkerSize', 5);
yline(axesList(5), 1000 * options.ControllerPeriod_s, '--', 'Controller period');
ylabel(axesList(5), 'Solve time [ms]');

stairs(axesList(6), solveTime_s, double(planUsable(rows)), 'LineWidth', 1.1);
yticks(axesList(6), [0 1]);
ylim(axesList(6), [-0.15 1.15]);
ylabel(axesList(6), 'Plan usable');

stairs(axesList(7), solveTime_s, double(shiftSteps(rows)), 'LineWidth', 1.1);
ylabel(axesList(7), 'Shift [steps]');
xlabel(axesList(7), 'Readable recording time [s]');

linkaxes(axesList, 'x');
xlim(axesList(1), window);
end

function columns = channel_names(dictionary, pathSuffix, originalNames)
% Use exact element names to exclude ControlDesk aliases.
columns = cell(1, numel(originalNames));
for k = 1:numel(originalNames)
    matches = endsWith(dictionary.OriginalPath, pathSuffix) & ...
        dictionary.OriginalName == originalNames(k);
    assert(nnz(matches) == 1, 'Expected one channel %s under %s.', ...
        originalNames(k), pathSuffix);
    columns{k} = char(dictionary.SignalName(matches));
end
end
