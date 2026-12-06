function [signals, channelDictionary, recordMetadata, horizon, initialization, a6] = ...
    convert_veos_recording(inputFile, outputFile)
%CONVERT_VEOS_RECORDING Convert a ControlDesk X/Y MAT export for plotting.
% Known ASM channels get group prefixes. Other numeric channels are kept
% under an other_ prefix and can be identified in channelDictionary.
% Output defaults to <recording>_readable.mat in the current folder.
% Data starts at the first solver update with both fellows active (time zero).
% The optional A6 timetable keeps launch and warm-start signals on their native clock.

arguments
    inputFile (1,1) string
    outputFile (1,1) string = ""
end

projectRoot = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(projectRoot, 'src'));

assert(isfile(inputFile), 'Recording file not found: %s', inputFile);
if outputFile == ""
    [~, inputName] = fileparts(inputFile);
    outputFile = fullfile(pwd, inputName + "_readable.mat");
end
% assert(~isfile(outputFile) && ~isfolder(outputFile), ...
%     'Choose a new output file. This converter will not overwrite %s.', outputFile);
[~, ~, extension] = fileparts(outputFile);
assert(strcmpi(extension, '.mat'), 'Output filename must end in .mat.');

% Locate the recording by structure, independent of its saved variable name.
loaded = load(inputFile);
variableNames = fieldnames(loaded);
isRecording = structfun(@(value) isstruct(value) && isscalar(value) && ...
    all(isfield(value, {'X', 'Y', 'Info', 'Description'})), loaded);
assert(nnz(isRecording) == 1, ...
    'Expected exactly one ControlDesk recording structure with X and Y data.');
recordingName = variableNames{isRecording};
recording = loaded.(recordingName);
assert(~isempty(recording.X) && ~isempty(recording.Y), ...
    'The recording needs at least one time base and one channel.');

%% Validate the source clocks and combine them without interpolation

timeBases = recording.X(:);
channels = recording.Y(:);
timeSeconds = cell(numel(timeBases), 1);
for k = 1:numel(timeBases)
    time = timeBases(k).Data;
    assert(isnumeric(time) && isreal(time) && isvector(time) && ...
        all(isfinite(time(:))), 'Time base X(%d) must be a finite numeric vector.', k);
    unit = lower(strtrim(string(timeBases(k).Unit)));
    assert(ismember(unit, ["", "s", "sec", "second", "seconds"]), ...
        'Time base X(%d) uses %s. This converter expects seconds.', k, unit);
    timeSeconds{k} = double(time(:));
    assert(all(diff(timeSeconds{k}) > 0), ...
        'Time base X(%d) must have strictly increasing timestamps.', k);
end

channelCount = numel(channels);
clockIndex = reshape([channels.XIndex], [], 1);
assert(numel(clockIndex) == channelCount && all(isfinite(clockIndex)) && ...
    all(clockIndex == fix(clockIndex) & clockIndex >= 1 & clockIndex <= numel(timeBases)), ...
    'Each channel must refer to a valid time base through XIndex.');

usedClocks = unique(clockIndex, 'stable');
firstClock = timeSeconds{usedClocks(1)};
identicalClocks = all(cellfun(@(time) isequal(time, firstClock), ...
    timeSeconds(usedClocks)));
if identicalClocks
    combinedTime = firstClock;
else
    combinedTime = unique(vertcat(timeSeconds{usedClocks}));
end
rowTimes = seconds(combinedTime);
assert(all(diff(rowTimes) > seconds(0)), ...
    'MATLAB duration cannot represent these timestamps as distinct row times.');
clockRows = cell(size(timeSeconds));
for k = reshape(usedClocks, 1, [])
    [found, clockRows{k}] = ismember(timeSeconds{k}, combinedTime);
    assert(all(found), 'A source timestamp is missing for X(%d).', k);
end

%% Name and copy each channel

readableNames = strings(channelCount, 1);
groups = strings(channelCount, 1);
units = strings(channelCount, 1);
originalNames = strings(channelCount, 1);
originalPaths = strings(channelCount, 1);
columns = cell(1, channelCount);
for k = 1:channelCount
    channel = channels(k);
    originalNames(k) = string(channel.Name);
    originalPaths(k) = string(channel.Path);
    [readableNames(k), groups(k), units(k)] = ...
        describe_channel(originalNames(k), originalPaths(k));

    values = channel.Data(:);
    sourceTime = timeSeconds{clockIndex(k)};
    assert((isnumeric(values) || islogical(values)) && ...
        isvector(channel.Data) && numel(values) == numel(sourceTime), ...
        'Y(%d), %s, must contain one numeric or logical value per timestamp.', ...
        k, originalNames(k));

    if identicalClocks
        columns{k} = values;
    else
        % The time union preserves recorded samples. Gaps are represented by NaN.
        rows = clockRows{clockIndex(k)};
        column = NaN(size(combinedTime));
        column(rows) = values;
        assert(isequaln(cast(column(rows), 'like', values), values), ...
            'Y(%d) would lose numeric precision when aligned.', k);
        columns{k} = column;
    end
end

validNames = matlab.lang.makeValidName(cellstr(readableNames));
readableNames = string(matlab.lang.makeUniqueStrings(validNames, {'Time'}));
signals = timetable(rowTimes, columns{:}, 'VariableNames', cellstr(readableNames));
signals.Properties.DimensionNames{1} = 'Time';
recordedUnits = reshape(string({channels.Unit}), [], 1);
displayUnits = recordedUnits;
displayUnits(displayUnits == "") = units(displayUnits == "");
signals.Properties.VariableUnits = cellstr(displayUnits.');
signals.Properties.VariableDescriptions = cellstr(originalPaths.');

channelDictionary = table((1:channelCount).', groups, readableNames, ...
    originalNames, originalPaths, recordedUnits, units, clockIndex, ...
    reshape(string({channels.Raster}), [], 1), ...
    reshape(string({channels.Device}), [], 1), ...
    reshape([channels.DownSampling], [], 1), ...
    reshape(string({channels.Description}), [], 1), ...
    'VariableNames', {'YIndex', 'Group', 'SignalName', 'OriginalName', ...
    'OriginalPath', 'RecordedUnit', 'InterpretedUnit', 'XIndex', ...
    'Raster', 'Device', 'DownSampling', 'Description'});

% Preserve all original metadata, including fields that the dictionary omits.
recordMetadata = recording;
recordMetadata.Y = rmfield(recording.Y, 'Data');
recordMetadata.SourceFile = inputFile;
recordMetadata.SourceVariable = recordingName;
recordMetadata.UsedTimeBaseIndices = usedClocks;
recordMetadata.IdenticalUsedTimeBases = identicalClocks;
recordMetadata.TimeBaseSampleCounts = cellfun(@numel, timeSeconds);
recordMetadata.TimeBaseMedianStep_s = cellfun(@(time) median(diff(time)), timeSeconds);

%% Verify all recorded samples against the timetable before saving

for k = 1:channelCount
    sourceTime = timeSeconds{clockIndex(k)};
    values = channels(k).Data(:);
    rows = clockRows{clockIndex(k)};
    restored = signals.(readableNames(k));
    assert(isequal(signals.Properties.RowTimes(rows), seconds(sourceTime)), ...
        'Timestamp verification failed for Y(%d), %s.', k, readableNames(k));
    assert(isequaln(cast(restored(rows), 'like', values), values), ...
        'Sample verification failed for Y(%d), %s.', k, readableNames(k));
end

% Detect solver updates before cropping so the first retained solve is preserved.
assert(any(originalNames == "P[18][40]"), ...
    'The recording needs the horizon parameters to find the maneuver start.');
horizon = ecu.veos_analysis.align_recorded_horizon(signals, channelDictionary);
initialization = decode_initialization(signals, channelDictionary, timeBases, clockRows);
a6 = read_a6_measurements(signals, channelDictionary, clockRows);
[signals, horizon, initialization, recordMetadata] = ...
    crop_to_maneuver(signals, horizon, initialization, recordMetadata);
if height(a6) > 0
    startTime = seconds(recordMetadata.Maneuver.SourceStartTime_s);
    a6 = a6(a6.Time >= startTime, :);
    a6.Time = a6.Time - startTime;
end
save(outputFile, 'signals', 'channelDictionary', 'recordMetadata', 'horizon', ...
    'initialization', 'a6', '-v7.3');
fprintf('Verified and saved %d channels across %d timestamps to:\n%s\n', ...
    width(signals), height(signals), outputFile);
end

function [signals, horizon, initialization, metadata] = ...
    crop_to_maneuver(signals, horizon, initialization, metadata)
firstSolve = find(horizon.ActiveAtSolve, 1, 'first');
assert(~isempty(firstSolve), 'No recorded solver update has both fellows active.');
start_s = horizon.Time_s(firstSolve);
startTime = seconds(start_s);

% Save the original anchor and use the maneuver clock for all exported samples.
metadata.Maneuver.SourceStartTime_s = start_s;
metadata.Maneuver.SourceFirstSolveIndex = firstSolve;
firstActiveTraffic = find(horizon.TrafficActive, 1, 'first');
metadata.Maneuver.SourceTrafficActiveTime_s = horizon.TrafficTime_s(firstActiveTraffic);

signals = signals(signals.Properties.RowTimes >= startTime, :);
signals.Properties.RowTimes = signals.Properties.RowTimes - startTime;

solveRows = firstSolve:numel(horizon.Time_s);
for field = ["X", "U", "P", "ObstacleSlack", "ObstacleMargin", "XGuess", "UGuess"]
    if isfield(horizon, field)
        horizon.(field) = horizon.(field)(:,:,solveRows);
    end
end
for field = ["SolverStatus", "SolverCost", "ActiveAtSolve"]
    horizon.(field) = horizon.(field)(solveRows);
end
horizon.Time_s = seconds(seconds(horizon.Time_s(solveRows)) - startTime);
horizon.ManeuverStart_s = 0;
horizon.FirstActiveSolveIndex = 1;
horizon.SolverTimeFromManeuver_s = horizon.Time_s;

trafficRows = seconds(horizon.TrafficTime_s) >= startTime;
horizon.TrafficTime_s = seconds(seconds(horizon.TrafficTime_s(trafficRows)) - startTime);
horizon.TrafficActive = horizon.TrafficActive(trafficRows);
horizon.TrafficActiveStart_s = horizon.TrafficTime_s(find(horizon.TrafficActive, 1, 'first'));

if initialization.Available
    keep = seconds(initialization.Time_s) >= startTime;
    for field = ["pi_before_solve", "lam_before_solve", "sl_before_solve", ...
            "su_before_solve", "pi_after_solve", "lam_after_solve"]
        if isfield(initialization, field)
            initialization.(field) = initialization.(field)(:,keep);
        end
    end
    for field = ["PiBefore", "PiAfter", "SlBefore", "SuBefore"]
        initialization.(field) = initialization.(field)(:,:,keep);
    end
    initialization.Time_s = seconds(seconds(initialization.Time_s(keep)) - startTime);
end

% Rebase each native clock and retain its first original row for traceability.
metadata.Maneuver.TimeBaseFirstSourceRow = NaN(size(metadata.TimeBaseSampleCounts));
for clock = 1:numel(metadata.X)
    times = seconds(double(metadata.X(clock).Data));
    keep = times >= startTime;
    firstRow = find(keep, 1, 'first');
    if ~isempty(firstRow)
        metadata.Maneuver.TimeBaseFirstSourceRow(clock) = firstRow;
    end
    metadata.X(clock).Data = seconds(times(keep) - startTime);
    metadata.TimeBaseSampleCounts(clock) = nnz(keep);
    metadata.TimeBaseMedianStep_s(clock) = median(diff(metadata.X(clock).Data));
end

fprintf('Maneuver time zero is source solve %d at %.6f s.\n', firstSolve, start_s);
end

function a6 = read_a6_measurements(signals, dictionary, clockRows)
% Keep every native measurement, including repeats between solver updates.
a6 = timetable();
channels = dictionary(dictionary.Group == "A6 measurements", :);
if isempty(channels)
    return
end
clock = unique(channels.XIndex);
assert(isscalar(clock), 'A6 launch measurements must share one clock.');
a6 = signals(clockRows{clock}, cellstr(channels.SignalName));

% Group xLaunch components in acados state order.
stateChannels = startsWith(channels.SignalName, "x_launch_");
stateNames = "x_launch_" + ["lateral_error_m", "heading_error_rad", ...
    "speed_error_mps", "lateral_velocity_mps", "yaw_rate_radps"];
if any(stateChannels)
    assert(all(ismember(stateNames, channels.SignalName)), 'Incomplete xLaunch measurement.');
    a6.x_launch = a6{:, cellstr(stateNames)};
    a6 = removevars(a6, cellstr(stateNames));
end
end

function initialization = decode_initialization(signals, dictionary, timeBases, clockRows)
% Give the shared decoder only the snapshot columns on their original clocks.
snapshotChannels = dictionary(dictionary.Group == "NLP initialization snapshots", :);
snapshotChannels.Timetable = strings(height(snapshotChannels), 1);
snapshotRecord.signals = struct();
snapshotRecord.metadata.TimeBases = timeBases;
for clock = unique(snapshotChannels.XIndex).'
    rows = snapshotChannels.XIndex == clock;
    tag = "clock_" + string(clock);
    snapshotChannels.Timetable(rows) = tag;
    snapshotRecord.signals.(tag) = signals(clockRows{clock}, ...
        cellstr(snapshotChannels.SignalName(rows)));
end
snapshotRecord.channelDictionary = snapshotChannels;
initialization = ecu.scalexio_analysis.read_initialization_snapshots(snapshotRecord);
end

function [name, group, unit] = describe_channel(rawName, path)
[field, index] = ecu.scalexio_analysis.initialization_channel(rawName, path);
if field ~= ""
    name = "solver_" + field + "_i" + compose('%04d', index);
    group = "NLP initialization snapshots";
    unit = "";
    return
end
% Match vector elements by ControlDesk's zero-based indices.
name = "other_" + rawName;
group = "Other";
unit = "";
wheel = ["FL", "FR", "RL", "RR"];
stateNames = ["lateral_error_m", "heading_error_rad", "speed_error_mps", ...
    "lateral_velocity_mps", "yaw_rate_radps"];
stateUnits = ["m", "rad", "m/s", "m/s", "rad/s"];

launchState = regexp(char(rawName), '^xLaunch\[([0-4])\]$', 'tokens', 'once');
solverInput = regexp(char(rawName), ...
    '^solverInputs\.(pi_init|lam_init|slacks_init)\[(\d+)\]$', 'tokens', 'once');
returnedSlack = regexp(char(rawName), '^Out1\[(\d+)\]$', 'tokens', 'once');

torque = regexp(char(rawName), '^(brake|drive)_torque_Nm\[([0-3])\]$', ...
    'tokens', 'once');
state = regexp(char(rawName), '^solverInputs\.lbx_0\[([0-4])\]$', ...
    'tokens', 'once');
command = regexp(char(rawName), '^command_Outport_1\[([0-2])\]$', ...
    'tokens', 'once');

if rawName == "sLaunch" && endsWith(path, "/predict_one_step_state")
    name = "s_launch";
    group = "A6 measurements";
    unit = "m";
elseif ~isempty(launchState) && endsWith(path, "/predict_one_step_state")
    index = str2double(launchState{1}) + 1;
    name = "x_launch_" + stateNames(index);
    group = "A6 measurements";
    unit = stateUnits(index);
elseif rawName == "In1" && endsWith(path, "/shiftSteps")
    name = "shift_steps";
    group = "A6 measurements";
elseif rawName == "In1" && endsWith(path, "/planUsable")
    name = "plan_usable";
    group = "A6 measurements";
elseif ~isempty(solverInput) && endsWith(path, "/assemble_problem")
    name = "solver_" + string(solverInput{1}) + "_i" + compose('%04d', str2double(solverInput{2}));
    group = "Solver initialization inputs";
elseif ~isempty(returnedSlack) && endsWith(path, "/telemetry_unwrapped/slack_values")
    name = "solver_slacks_after_solve_i" + compose('%04d', str2double(returnedSlack{1}));
    group = "Solver diagnostics";
elseif ~isempty(torque)
    index = str2double(torque{2}) + 1;
    name = "act_" + string(torque{1}) + "_" + wheel(index) + "_Nm";
    group = "Actuation commands";
    unit = "N*m";
elseif rawName == "steering_wheel_deg"
    name = "act_steering_wheel_deg";
    group = "Actuation commands";
    unit = "deg";
elseif ~isempty(state)
    index = str2double(state{1}) + 1;
    name = "mpc_lbx0_" + stateNames(index);
    group = "MPC initial state bounds";
    unit = stateUnits(index);
elseif ~isempty(command)
    names = ["cmd_Fx_N", "cmd_Fy_N", "cmd_Mz_Nm"];
    commandUnits = ["N", "N", "N*m"];
    index = str2double(command{1}) + 1;
    name = names(index);
    group = "Controller wrench request";
    unit = commandUnits(index);
elseif endsWith(path, "/horizon_prep")
    rawNames = ["P[1][0]", "P[9][0]", "P[13][0]", "P[17][0]", "P[18][0]", ...
        "P[10][0]", "P[14][0]"];
    names = ["horizon_ego_station_m", "horizon_fellow1_station_m", ...
        "horizon_fellow2_station_m", "horizon_road_lower_m", "horizon_road_upper_m", ...
        "horizon_fellow1_lateral_offset_m", "horizon_fellow2_lateral_offset_m"];
    [known, index] = ismember(rawName, rawNames);
    if known
        name = names(index);
        group = "Horizon at node zero";
        unit = "m";
    end
elseif rawName == "Out1" && contains(path, "/telemetry_unwrapped/")
    block = extractAfter(path, "/telemetry_unwrapped/");
    name = block;
    group = "Solver diagnostics";
    if block == "solver_time_s"
        unit = "s";
    elseif block == "sqp_iterations"
        name = "solver_sqp_iterations";
    end
elseif rawName == "Out1" && endsWith(path, "/Pos_x_Vehicle_CoorSys_E[m]")
    name = "ego_x_m";
    group = "Ego position";
    unit = "m";
elseif rawName == "Out1" && endsWith(path, "/Pos_y_Vehicle_CoorSys_E[m]")
    name = "ego_y_m";
    group = "Ego position";
    unit = "m";
elseif rawName == "Out1" && endsWith(path, "/Angle_SteeringWheel[deg]")
    name = "ego_steering_wheel_deg";
    group = "Actuation feedback";
    unit = "deg";
elseif ismember(rawName, ["Fellow1_StationGap", "Fellow2_StationGap"])
    name = "traffic_fellow" + extractBetween(rawName, "Fellow", "_StationGap") + "_station_gap_m";
    group = "Traffic gaps";
    unit = "m";
end
end
