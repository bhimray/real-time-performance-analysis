function source = descriptorHistorySignals(readable, records, signals)
%DESCRIPTORHISTORYSIGNALS Read exact native history identities and diagnostics.
% Direct results must match launch/run IDs; legacy scalar bindings stay available.
source.Times = [records.Time_s].';
source.Usable = ecu.s3b.offline_tools.descriptorSignal(readable,signals.Usable);
source.ResultTicks = ecu.s3b.offline_tools.descriptorSignal( ...
    readable,signals.ResultJobTick,source.Usable.Time_s);
source.LaunchTicks = ecu.s3b.offline_tools.descriptorSignal( ...
    readable,signals.LaunchJobTick,source.Times);
source.Caps = ecu.s3b.offline_tools.descriptorSignal(readable,signals.Cap,source.Times);
source.ClocksKnown = source.Usable.Available && source.ResultTicks.Available && ...
    source.LaunchTicks.Available && ...
    isequal(source.Usable.Time_s,source.ResultTicks.SampleTime_s) && ...
    isequal(source.Times,source.LaunchTicks.SampleTime_s);
source.Direct = isfield(readable,'horizon') && isfield(readable.horizon,'OutputSource') && ...
    string(readable.horizon.OutputSource) == "direct_sfunction";
source.ValidSolve = true(numel(records),1);
source.RunPerSolve = zeros(numel(records),1);
source.RunAtEvent = zeros(numel(source.Usable.Time_s),1);
source.Residuals = nan(numel(records),4);
if ~source.Direct
    names = ["solver_kkt_stationarity","solver_kkt_equality", ...
        "solver_kkt_inequality","solver_kkt_complementarity"];
    for column = 1:4
        signal = ecu.s3b.offline_tools.descriptorSignal( ...
            readable,struct('SignalName',names(column)),source.Times);
        exact = signal.SampleTime_s == source.Times;
        source.Residuals(exact,column) = signal.Values(exact);
    end
    return
end
source.ValidSolve(:) = false;
required = {'Time_s','resultValid','resultJobTick','resultRunId','kkt_residuals'};
if ~isfield(signals,'RunId') || ~isfield(readable,'solverOutputs') || ...
        ~all(isfield(readable.solverOutputs,required))
    source.ClocksKnown = false;
    return
end
run = ecu.s3b.offline_tools.descriptorSignal(readable,signals.RunId,source.Times);
events = ecu.s3b.offline_tools.descriptorSignal(readable,signals.RunId,source.Usable.Time_s);
source.ClocksKnown = source.ClocksKnown && run.Available && events.Available && ...
    isequal(run.SampleTime_s,source.Times) && ...
    isequal(events.SampleTime_s,source.Usable.Time_s) && ...
    source.Usable.XIndex == source.ResultTicks.XIndex && ...
    source.Usable.XIndex == source.LaunchTicks.XIndex && ...
    source.Usable.XIndex == run.XIndex;
source.RunPerSolve = run.Values;
source.RunAtEvent = events.Values;
outputs = readable.solverOutputs;
[found,position] = ismember(source.Times,outputs.Time_s(:));
rows = find(found);
native = position(rows);
source.ValidSolve(rows) = reshape(outputs.resultValid(native),[],1) == 1 & ...
    reshape(outputs.resultJobTick(native),[],1) == source.LaunchTicks.Values(rows) & ...
    reshape(outputs.resultRunId(native),[],1) == run.Values(rows) & ...
    source.LaunchTicks.Values(rows) > 0;
source.Residuals(rows,:) = outputs.kkt_residuals(:,native).';
source.Residuals(~source.ValidSolve,:) = NaN;
end
