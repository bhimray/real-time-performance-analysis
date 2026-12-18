function record = decodeDirectSolver(record, step)
%DECODEDIRECTSOLVER Decode the verified five-state/N40 S-function Out1..Out26.
% All original channels remain in signals/metadata. These views do not resample,
% crop, repair nonfinite values, shift outputs, or infer plan usability.
arguments
    record (1,1) struct
    step (1,1) double {mustBeFinite,mustBePositive}
end
names = ["u0","utraj","xtraj","slack_values","status","cost", ...
    "kkt_residuals","x1","cpu_time","cpu_time_qp","cpu_time_lin", ...
    "sqp_iter","qp_iter_history","residual_history","history_length", ...
    "lam_stage0","pi_in","lam_in","sl_in","su_in","pi_after","lam_after", ...
    "solverResetAck","resultValid","resultRunId","resultJobTick"];
widths = [3 120 205 400 1 1 4 5 1 1 1 1 201 804 1 36 ...
    200 1050 200 200 200 1050 1 1 1 1];
outputs = struct('Available', true, 'Source', "direct_sfunction");
for port = 1:numel(names)
    shape = [widths(port) 1];
    if port == 14
        shape = [4 201];
    end
    [values, time] = ecu.scalexio_analysis.readRecordedArray( ...
        record, ...
        "Out"+port, ...
        "/acados_solver/S-Function", ...
        shape);
    if port == 1
        outputs.Time_s = time;
    else
        assert(isequal(time, outputs.Time_s), ...
            'ecu:RecordingArrayClocks', 'Direct solver output clocks differ.');
    end
    outputs.(names(port)) = values;
end
outputs.PortMap = table( ...
    (1:numel(names)).', ...
    names.', ...
    widths.', ...
    VariableNames={'Port','Field','Width'});
record.solverOutputs = outputs;
record.iterateHistory = ecu.scalexio_analysis.decodeIterateHistory(record, outputs);
record.initialization = ecu.scalexio_analysis.read_initialization_snapshots(record);

%% Read the actual frozen solver inputs on the same native clock
inputNames = ["parameter_traj","lbx_0","lh_0","uh_0","lh","uh"];
inputWidths = [779 5 5 5 195 195];
inputs = struct();
for index = 1:numel(inputNames)
    [values, time] = ecu.scalexio_analysis.readRecordedArray( ...
        record, ...
        "solverInputs."+inputNames(index), ...
        "/assemble_problem", ...
        [inputWidths(index) 1]);

    assert(isequal(time, outputs.Time_s), ...
        'ecu:RecordingArrayClocks', 'Solver input and output clocks differ.');

    inputs.(inputNames(index)) = values;
end
count = numel(outputs.Time_s);
slacks = reshape(outputs.slack_values, 10, 40, count);
horizon = struct();
horizon.Available = true;
horizon.Time_s = outputs.Time_s;
horizon.PredictionStep_s = step;
horizon.StateStageTime_s = (0:40)*step;
horizon.InputStageTime_s = (0:39)*step;
horizon.ConstraintStageTime_s = (0:39)*step;
horizon.P = reshape(inputs.parameter_traj, 19, 41, count);
horizon.X0 = inputs.lbx_0;
horizon.X = reshape(outputs.xtraj, 5, 41, count);
horizon.U = reshape(outputs.utraj, 3, 40, count);
horizon.LowerSlack = slacks(1:5,:,:);
horizon.UpperSlack = slacks(6:10,:,:);
horizon.ObstacleSlack = horizon.LowerSlack(4:5,:,:);
horizon.ConstraintLower = cat(2, ...
    reshape(inputs.lh_0,5,1,count), reshape(inputs.lh,5,39,count));
horizon.ConstraintUpper = cat(2, ...
    reshape(inputs.uh_0,5,1,count), reshape(inputs.uh,5,39,count));
horizon.SolverStatus = outputs.status.';
horizon.SolverCost = outputs.cost.';
horizon.SolverSuccess = outputs.status.' == 0;
horizon.ResultValid = outputs.resultValid.';
horizon.ResultRunId = outputs.resultRunId.';
horizon.ResultJobTick = outputs.resultJobTick.';
horizon.ReturnedX0Available = true;
horizon.U0Available = true;
horizon.PMatchesSolverInput = true;
horizon.OutputSource = "direct_sfunction";
horizon.EstimatedInputTime_s = outputs.Time_s-outputs.cpu_time.';
horizon.LamStage0 = outputs.lam_stage0;
horizon.StateNames = ["lateral_error","heading_error","speed_error", ...
    "lateral_velocity","yaw_rate"];
horizon.StateUnits = ["m","rad","m/s","m/s","rad/s"];
horizon.InputNames = ["Fx","Fy","Mz"];
horizon.InputUnits = ["N","N","N*m"];
layout = ecu.control.parameter_layout();
horizon.ParameterNames = string(layout.names(:));
horizon.ConstraintNames = ["lateral_velocity","yaw_rate","lateral_error", ...
    "obstacle1","obstacle2"];
horizon.ValidPrediction = horizon.SolverSuccess & outputs.resultValid.' == 1;
horizon.ActiveSlots = nan(2,count);
horizon.TrafficActive = false(count,1);
horizon.Note = "True returned X/U, including X0/U0. ResultValid identifies a returned result; it is not the A6 usability decision. Raw reset/stale samples remain retained.";
record.horizon = horizon;

%% Canonical scalar diagnostics use the direct outputs, not shifted aliases
record.solver = timetable( ...
    seconds(outputs.Time_s), ...
    outputs.status.', ...
    outputs.cost.', ...
    outputs.sqp_iter.', ...
    outputs.cpu_time.', ...
    outputs.cpu_time_qp.', ...
    outputs.cpu_time_lin.', ...
    outputs.resultValid.', ...
    outputs.resultRunId.', ...
    outputs.resultJobTick.', ...
    VariableNames={'solver_status','solver_cost','solver_sqp_iterations', ...
    'solver_time_s','solver_qp_time_s','solver_linearization_time_s', ...
    'result_valid','result_run_id','result_job_tick'});
record.solver.Properties.DimensionNames{1} = 'Time';
lengths = outputs.history_length.';

assert(all(isfinite(lengths) & lengths == fix(lengths) & lengths >= 0 & lengths <= 201), ...
    'ecu:RecordingHistoryLength', 'Direct history lengths must be integers in 0:201.');

record.solverHistory = struct();
record.solverHistory.Available = true;
record.solverHistory.Time_s = outputs.Time_s;
record.solverHistory.Residuals = reshape(outputs.residual_history,4,201,count);
record.solverHistory.QpIterations = outputs.qp_iter_history;
record.solverHistory.Length = lengths;
record.solverHistory.IterationIndex = 0:200;
record.solverHistory.ResidualNames = ["stationarity","equality","inequality","complementarity"];
record.solverHistory.ValidRows = (0:200).' < lengths.' & outputs.resultValid == 1;
record.solverHistory.Note = "Native buffers are retained. Length zero is allowed during reset; ValidRows also requires resultValid. Iteration histories are diagnostics, not per-iteration X/U.";
record.timing = timetable( ...
    seconds(outputs.Time_s), ...
    outputs.Time_s, ...
    [NaN;diff(outputs.Time_s)], ...
    outputs.cpu_time.', ...
    outputs.Time_s-outputs.cpu_time.', ...
    outputs.cpu_time.' > step, ...
    VariableNames={'recorded_time_s','sample_interval_s','solver_time_s', ...
    'estimated_input_time_s','solver_exceeds_nominal_period'});
record.timing.Properties.DimensionNames{1} = 'Time';
record.timing.Properties.VariableUnits = {'s','s','s','s','1'};

%% Preserve the existing full traffic-slot view when it was recorded
record.traffic = struct('Available',false);
dictionary = record.channelDictionary;
if any(endsWith(dictionary.OriginalPath,"/Fellow") & dictionary.OriginalName == "signal1[119]")
    [flat, time] = ecu.scalexio_analysis.readRecordedArray( ...
        record, ...
        "signal1", ...
        "/Fellow", ...
        [120 1]);
    traffic = reshape(flat,30,4,[]);
    flags = squeeze(traffic(:,3,:)).';

    assert(all(flags == 0 | flags == 1,'all'), ...
        'ecu:RecordingTraffic', 'Traffic flags must be zero or one.');

    record.traffic.Available = true;
    record.traffic.Time_s = time;
    record.traffic.SlotIndex = 1:30;
    record.traffic.Offset_m = squeeze(traffic(:,1,:)).';
    record.traffic.Station_m = squeeze(traffic(:,2,:)).';
    record.traffic.Active = logical(flags);
    record.traffic.Speed_kph = squeeze(traffic(:,4,:)).';
    record.traffic.Speed_mps = record.traffic.Speed_kph/3.6;
    record.traffic.ActiveCount = sum(record.traffic.Active,2);
    if isequal(time, outputs.Time_s)
        record.horizon.TrafficActive = record.traffic.ActiveCount == 2;
        for sample = reshape(find(record.horizon.TrafficActive),1,[])
            slots = find(record.traffic.Active(sample,:));
            record.horizon.ActiveSlots(:,sample) = slots(:);
        end
    end
end
end
