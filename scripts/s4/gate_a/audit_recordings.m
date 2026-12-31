function artifact = audit_recordings(folder, options)
%AUDIT_RECORDINGS Audit raw ControlDesk Gate A MAT exports, without target work.
% Calibration uses last 5 s of common coverage; dry-run rows use unique valid IDs.
arguments
    folder (1,1) string = fullfile(ecu.io.dataRoot(),"Gate_A")
    options.OutputFolder (1,1) string = ""
end
files = dir(fullfile(folder,'*.mat'));
assert(~isempty(files),'ecu:s4:GateFiles','No MAT recordings in %s.',folder);
fileRows = cell(numel(files),1);
calRows = cell(0,1);
solveRows = cell(0,1);
recordRows = cell(0,1);
for index = 1:numel(files)
    file = fullfile(folder,files(index).name);
    fprintf('Gate A audit %d/%d: %s\n',index,numel(files),files(index).name);
    loaded = load(file);
    fields = fieldnames(loaded);
    assert(isscalar(fields),'ecu:s4:GateSchema','Expected one raw recording variable.');
    raw = loaded.(fields{1});
    assert(all(isfield(raw,{'X','Y','Description'})), ...
        'ecu:s4:GateSchema','Expected raw ControlDesk X/Y/Description.');
    paths = string({raw.Y.Path}).';
    names = string({raw.Y.Name}).';
    devices = string({raw.Y.Device}).';
    li = find(paths == "Model Root/cache_lines_applied");
    ci = find(paths == "Model Root/result_valid");
    assert(isscalar(li) && isscalar(ci),'ecu:s4:GateChannels','Load/controller bindings are ambiguous or absent.');
    loadDevice = devices(li);
    controllerDevice = devices(ci);
    loadClock = raw.Y(li).XIndex;
    controllerClock = raw.Y(ci).XIndex;
    loadTime = double(raw.X(loadClock).Data(:));
    controllerTime = double(raw.X(controllerClock).Data(:));
    assert(all(diff(loadTime)>0) && all(diff(controllerTime)>0), ...
        'ecu:s4:GateClock','Native clocks must be increasing.');
    root = @(path) signal(raw,paths,names,devices,"Model Root/"+path,"",controllerDevice,controllerClock);
    loadRoot = @(path) signal(raw,paths,names,devices,"Model Root/"+path,"",loadDevice,loadClock);
    loadRTOS = @(name) signal(raw,paths,names,devices,"",name,loadDevice,loadClock);
    controllerRTOS = @(name) signal(raw,paths,names,devices,"",name,controllerDevice,controllerClock);
    k = loadRoot("cache_lines_applied");
    tt = loadRTOS("Task Turnaround Time");
    lc = loadRTOS("Task Call Counter");
    lo = loadRTOS("Overrun Count");
    co = controllerRTOS("Overrun Count");
    cc = controllerRTOS("Task Call Counter");
    ct = controllerRTOS("Task Turnaround Time");
    armed = root("armed");
    busy = root("busy");
    execute = signal(raw,paths,names,devices,"Model Root/ReplayDriver","execute",controllerDevice,controllerClock);
    idle = all(armed==0 & busy==0 & execute==0);
    windowEnd = min(controllerTime(end),loadTime(end));
    windowStart = windowEnd-5;
    window = loadTime >= windowStart & loadTime <= windowEnd;
    assert(windowStart >= max(controllerTime(1),loadTime(1)), ...
        'ecu:s4:GateWindow','Less than 5 seconds of common coverage.');
    wk = unique(k(window));
    assert(isscalar(wk),'ecu:s4:GateLoad','Applied K changes in the summary window.');
    q = percentile(tt(window),[0.05 0.5 0.95]);
    buffer = loadRoot("buffer_bytes");
    init = loadRoot("load_init_status");
    step = loadRoot("load_step_status");
    loadErrors = nnz(init(window)~=0 | step(window)~=0);
    invalid = nnz(~isfinite(tt(window)) | tt(window)<=0);
    missing = sum(max(diff(lc(window))-1,0));
    resets = nnz(diff(lc(window))<0 | diff(lo(window))<0);
    loadDelta = lo(find(window,1,'last'))-lo(find(window,1));
    controllerDelta = co(end)-co(1);
    level = root("load_level_pct");
    present = root("load_model_present");
    warmup = root("warmup_active");
    session = root("session_id");
    resultId = root("result_solve_id");
    valid = root("result_valid");
    eligible = find(valid==1 & resultId>0);
    [~,first] = unique(resultId(eligible),'stable');
    events = eligible(first);
    n = numel(events);
    completed = root("completed_solve_count");
    done = signal(raw,paths,names,devices,"Model Root/ReplayDriver","done",controllerDevice,controllerClock);
    fault = signal(raw,paths,names,devices,"Model Root/ReplayDriver","fault",controllerDevice,controllerClock);
    failure = root("failure_reason");
    caps = root("commanded_cap");
    iterations = root("sqp_iterations");
    status = root("solver_status");
    solverTime = root("solver_time_s");
    record = root("record_id");
    repetition = root("repetition_id");
    solveId = root("solve_id");
    requested = root("requested_record_id");
    aligned = nan(n,1);
    paired = false(n,1);
    for event = 1:n
        j = events(event);
        if j < numel(cc) && cc(j+1)-cc(j)==1
            aligned(event) = ct(j+1);
            paired(event) = true;
        end
    end
    if n > 0
        eventRows = table(repmat(string(files(index).name),n,1),controllerTime(events), ...
            session(events),resultId(events),record(events),repetition(events), ...
            solveId(events),requested(events),caps(events),iterations(events),status(events), ...
            solverTime(events),ct(events),aligned,paired,level(events), ...
            VariableNames={'File','Time_s','SessionId','ResultSolveId','RecordId','RepetitionId', ...
            'SolveId','RequestedRecordId','CommandedCap','ExecutedIterations','SolverStatus', ...
            'SolverTime_s','ConcurrentTaskTurnaround_s','NextCallTaskTurnaround_s', ...
            'NextCallCounterVerified','LoadLevel_pct'});
        solveRows{end+1,1} = eventRows; %#ok<AGROW>
        for rid = unique(record(events)).'
            mask = record(events)==rid;
            times = percentile(solverTime(events(mask)),[0.05 0.5 0.95]);
            turns = percentile(aligned(mask),[0.05 0.5 0.95]);
            recordRows{end+1,1} = table(string(files(index).name),median(level(events(mask))), ...
                rid,nnz(mask),numel(unique(repetition(events(mask)))),times(1),times(2),times(3), ...
                turns(1),turns(2),turns(3),nnz(iterations(events(mask))~=5), ...
                VariableNames={'File','LoadLevel_pct','RecordId','Trials','UniqueRepetitions', ...
                'SolverP05_s','SolverMedian_s','SolverP95_s','TaskP05_s','TaskMedian_s', ...
                'TaskP95_s','NonFiveIterationTrials'}); %#ok<AGROW>
        end
    end
    type = "dry_run";
    if idle
        type = "idle_calibration";
        calRows{end+1,1} = table(string(files(index).name),wk,q(1),q(2),q(3),max(tt(window)), ...
            nnz(window),windowStart,windowEnd,idle,loadErrors,loadDelta,missing,resets,invalid, ...
            VariableNames={'File','CacheLines','P05_s','MeasuredTurnaround_s','P95_s','Maximum_s', ...
            'SampleCount','WindowStart_s','WindowEnd_s','ControllerIdle','LoadErrors', ...
            'OverrunDelta','MissingCounterSteps','CounterResets','InvalidSamples'}); %#ok<AGROW>
    end
    fileRows{index} = table(string(files(index).name),type,numel(raw.Y), ...
        controllerTime(end)-controllerTime(1),wk,q(2),min(buffer),max(buffer), ...
        idle,n,numel(unique(record(events))),completed(end), ...
        nnz(iterations(events)==5),nnz(status(events)==2), ...
        nnz(resultId(events)~=solveId(events)),nnz(record(events)~=requested(events)), ...
        nnz(paired),percentile(abs(aligned-solverTime(events)),0.5), ...
        controllerDelta,lo(end)-lo(1),done(end),nnz(fault~=0 | failure~=0), ...
        nnz(warmup~=0),min(level),max(level),min(present),max(present), ...
        double(raw.Description.Measurement.Length),string(raw.Description.General.DateTime), ...
        VariableNames={'File','RecordingType','Channels','Duration_s','CacheLines', ...
        'LoadMedianLast5s_s','BufferMin_bytes','BufferMax_bytes','ControllerIdle', ...
        'ValidUniqueSolves','UniqueRecords','CompletedCounterFinal','FiveIterationTrials', ...
        'Status2Trials','SolveIdMismatches','RecordIdMismatches','NextCallPairs', ...
        'MedianAbsTaskSolverDifference_s','ControllerOverrunDelta','LoadOverrunDelta', ...
        'DoneFinal','FaultSamples','WarmupActiveSamples','LoggedLoadLevelMin_pct', ...
        'LoggedLoadLevelMax_pct','LoadModelPresentMin','LoadModelPresentMax', ...
        'RecordingLength_s','SourceDateTime'});
    clear loaded raw
end
artifact = struct('Files',vertcat(fileRows{:}),'CalibrationTrials',vertcat(calRows{:}), ...
    'Solves',vertcat(solveRows{:}),'PerRecord',vertcat(recordRows{:}), ...
    'Method',"Native clocks; calibration last 5s common coverage; nearest-rank percentiles; unique valid result IDs; next-call turnaround requires call counter +1", ...
    'Scope',"Evidence audit only: no target execution, calibration freeze or full S4/S6 conformance verdict");
artifact.CalibrationTrials.ValidTrial = artifact.CalibrationTrials.ControllerIdle & ...
    artifact.CalibrationTrials.LoadErrors == 0 & artifact.CalibrationTrials.OverrunDelta == 0 & ...
    artifact.CalibrationTrials.MissingCounterSteps == 0 & artifact.CalibrationTrials.CounterResets == 0 & ...
    artifact.CalibrationTrials.InvalidSamples == 0;
artifact.NominalMappingSource = "origin/scalexio_model_lab 66acf18e: cal_01/calibration_table.csv; candidates pending freeze";
% Nominal level/K selections are the explicit lab-branch cal_01 candidates.
levels = [0;1;2;5;10;25;50;75;100];
cacheLines = [0;2500;5100;13100;26400;66400;133000;200000;260000];
[found,order] = ismember(cacheLines,artifact.CalibrationTrials.CacheLines);
assert(all(found),'ecu:s4:GateCalibrationCoverage','Missing a lab-branch nominal-level candidate.');
artifact.Calibration = [table(levels,VariableNames={'Level_pct'}),artifact.CalibrationTrials(order,:)];
artifact.Calibration.TargetTurnaround_s = levels*1e-5;
artifact.Calibration.TargetTurnaround_s(end) = 0.0009;
artifact.Calibration.TargetError_pct = 100*(artifact.Calibration.MeasuredTurnaround_s- ...
    artifact.Calibration.TargetTurnaround_s)./artifact.Calibration.TargetTurnaround_s;
artifact.Calibration.TargetError_pct(1) = NaN;
artifact.Calibration.MeasuredPeriodUtilization_pct = 100*artifact.Calibration.MeasuredTurnaround_s/0.001;
% Give exported MAT sources their own hashes; archived MF4 hashes are distinct.
artifact.Files.SourceSHA256 = strings(height(artifact.Files),1);
for index = 1:height(artifact.Files)
    artifact.Files.SourceSHA256(index) = string(ecu.io.fileSha256(fullfile(folder,artifact.Files.File(index))));
end
artifact.Presentation = summarize_gate_audit(artifact);
if strlength(options.OutputFolder)>0
    ecu.s4.support.saveArtifact(options.OutputFolder,'gate_recording_audit',artifact);
    writetable(artifact.Presentation.Calibration,fullfile(options.OutputFolder,'calibration_presentation.csv'));
    writetable(artifact.Presentation.DryRun,fullfile(options.OutputFolder,'dry_run_presentation.csv'));
    writetable(artifact.Presentation.ControllerByRecord,fullfile(options.OutputFolder,'controller_turnaround_by_record.csv'));
    writetable(artifact.Presentation.TaskTiming,fullfile(options.OutputFolder,'task_turnaround_summary.csv'));
end
end

function values = signal(raw, paths, names, devices, path, name, device, clock)
% Resolve an observed native path/device; missing or mixed-clock signals fail.
match = devices == device;
if strlength(path)>0
    match = match & paths == path;
end
if strlength(name)>0
    match = match & names == name;
end
index = find(match);
assert(isscalar(index),'ecu:s4:GateBinding','Missing/ambiguous channel: %s / %s / %s.',device,path,name);
assert(raw.Y(index).XIndex == clock,'ecu:s4:GateClock','Signal clock differs from its native task.');
values = double(raw.Y(index).Data(:));
end

function values = percentile(data, probabilities)
% Use the assignment nearest-rank convention; preserve raw outliers.
data = sort(data(isfinite(data)));
values = nan(size(probabilities));
if ~isempty(data)
    values = reshape(data(max(1,ceil(probabilities*numel(data)))),size(probabilities));
end
end

