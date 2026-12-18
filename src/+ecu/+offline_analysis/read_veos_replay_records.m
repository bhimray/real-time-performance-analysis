function records = read_veos_replay_records(samples, dictionary, events, config)
%READ_VEOS_REPLAY_RECORDS Decode the saved VEOS event rows for offline replay.
assert(config.nx == 5 && config.nu == 3 && config.np == 19 && config.N == 40, ...
    'The recorded VEOS channel layout requires five states, three inputs and N = 40.');
assert(isequal(events.Time_s, seconds(samples.Properties.RowTimes)) && ...
    isequaln(events.SolverStatus, double(samples.solver_status)), ...
    'The saved event table does not match its signal rows.');

% Step 1 saves these channels on the native status clock, already selected by event.
% ControlDesk can log aliases such as solverInputs.lbx_0[0](2).
% The grid reader expects one original channel per element.
isInputAlias = endsWith(dictionary.OriginalPath, "/assemble_problem") & ...
    contains(dictionary.OriginalName, "](");
dictionary(isInputAlias, :) = [];
dictionary.Timetable = repmat("controller", height(dictionary), 1);
capture.channelDictionary = dictionary;
capture.signals.controller = samples;
clock = unique(dictionary.XIndex);
assert(isscalar(clock), 'Expected one saved controller clock.');
capture.metadata.TimeBases(clock).Data = events.Time_s;
initialization = ecu.scalexio_analysis.read_initialization_snapshots(capture);
assert(initialization.Available, ...
    'Full replay needs incoming pi, lam, sl and su plus the returned pi in Out17–Out21.');

N = config.N;
readInput = @(name, nRows, nColumns) ...
    ecu.offline_analysis.read_recorded_grid(capture, "solverInputs." + name, nRows, nColumns);
x0 = readInput("lbx_0", 5, 1);
assert(isequaln(x0, readInput("ubx_0", 5, 1)), 'The recorded launch bounds differ.');
parameters = readInput("parameter_traj", 19, N+1);
warmX = readInput("x_init", 5, N+1);
warmU = readInput("u_init", 3, N);
lower = cat(2, readInput("lh_0", 5, 1), readInput("lh", 5, N-1));
upper = cat(2, readInput("uh_0", 5, 1), readInput("uh", 5, N-1));

% Saved histories are padded. Use history_length for the valid rows.
historyRows = 201;
qpNames = "Out1[" + (0:historyRows-1).' + "]";
[component, iteration] = ndgrid(0:3, 0:historyRows-1);
residualNames = "Out1[" + component(:) + "][" + iteration(:) + "]";
qpHistory = read_channels(samples, dictionary, "/telemetry_unwrapped/qp_iteration_history", qpNames);
residualHistory = read_channels(samples, dictionary, "/telemetry_unwrapped/residual_history", residualNames);
lam0 = read_channels(samples, dictionary, "/telemetry_unwrapped/lam_stage0", "Out1[" + (0:35).' + "]");
slacks = read_channels(samples, dictionary, "/telemetry_unwrapped/slack_values", "Out1[" + (0:399).' + "]");

% VEOS logs shifted predictions. The original returned X0 and U0 are unavailable.
x = read_prediction(samples, dictionary, "x_pred", 5, N+1);
u = read_prediction(samples, dictionary, "u_pred", 3, N);
lamOffsets = [0 cumsum(initialization.LamStageWidths)];
prototype = ecu.offline_analysis.empty_record();
prototype.RecordedPi = [];
records = repmat(prototype, height(events), 1);
for k = 1:height(events)
    record = prototype;
    record.Index = events.SolveIndex(k);
    record.Time_s = events.Time_s(k);
    record.X0 = x0(:,1,k);
    record.P = parameters(:,:,k);
    record.WarmX = warmX(:,:,k);
    record.WarmU = warmU(:,:,k);
    record.LowerBounds = lower(:,:,k);
    record.UpperBounds = upper(:,:,k);
    record.BoundsOrigin = "Recorded VEOS solver input";

    incoming.x = num2cell(record.WarmX, 1).';
    incoming.u = num2cell(record.WarmU, 1).';
    incoming.pi = num2cell(initialization.PiBefore(:,:,k), 1).';
    incoming.sl = [num2cell(initialization.SlBefore(:,:,k), 1).'; {zeros(0,1)}];
    incoming.su = [num2cell(initialization.SuBefore(:,:,k), 1).'; {zeros(0,1)}];
    packedLam = initialization.lam_before_solve(:,k);
    incoming.lam = arrayfun(@(j) packedLam(lamOffsets(j)+1:lamOffsets(j+1)), ...
        (1:N+1).', 'UniformOutput', false);
    record.InitialIterate = incoming;

    record.RecordedX = [NaN(5,1), x(:,1:N,k)];
    record.RecordedU = [NaN(3,1), u(:,1:N-1,k)];
    stageSlacks = reshape(slacks(:,k), 10, N);
    record.RecordedLowerSlack = stageSlacks(1:5,:);
    record.RecordedUpperSlack = stageSlacks(6:10,:);
    record.RecordedLam0 = lam0(:,k);
    record.RecordedPi = initialization.PiAfter(:,:,k);
    record.RecordedStatus = events.SolverStatus(k);
    record.RecordedIterations = events.SQPIterations(k);
    record.RecordedCost = double(samples.solver_cost(k));
    record.RecordedTime_s = double(samples.solver_time_s(k));
    record.RecordedQpTime_s = double(samples.qp_time_s(k));

    validRows = double(samples.history_length(k));
    validateattributes(validRows, {'double'}, {'scalar','integer','>=',1,'<=',historyRows});
    residual = reshape(residualHistory(:,k), 4, historyRows);
    record.RecordedResiduals = residual(:,1:validRows).';
    record.RecordedQpIterations = qpHistory(1:validRows,k);
    records(k) = record;
end
end

function prediction = read_prediction(samples, dictionary, name, rowCount, columnCount)
[component, stage] = ndgrid(0:rowCount-1, 0:columnCount-1);
names = name + "[" + component(:) + "][" + stage(:) + "]";
values = read_channels(samples, dictionary, "/warm_start", names);
prediction = reshape(values, rowCount, columnCount, []);
end

function values = read_channels(samples, dictionary, path, names)
entries = find(endsWith(dictionary.OriginalPath, path));
[found, order] = ismember(names, dictionary.OriginalName(entries));
assert(all(found), 'Missing recorded channel(s) under %s.', path);
values = double(samples{:, cellstr(dictionary.SignalName(entries(order)))}).';
end
