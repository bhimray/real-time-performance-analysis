function result = analyze_scalexio_realtime(sourceFile, options)
%ANALYZE_SCALEXIO_REALTIME Plot native ControlDesk timing and vehicle signals.
% result = analyze_scalexio_realtime(file, TimeRange_s=[1 6], ...
%     Groups=["timing","counters"], ControllerPeriod_s=0.05);
% Reads raw X/Y exports directly. Does not convert, resample, rebase or save data.
% Times remain on the recording clock. RTOS and solver values are shown as
% logged: they may describe different invocations at the same saved timestamp.
% ControllerPeriod_s is optional: acquisition spacing does not prove task period.
% Outputs: Signals (native t/y and Y index), Summary, OverrunIntervals, Figures.
arguments
    sourceFile (1,1) string
    options.Groups (1,:) string = ["timing","counters","solver","motion"]
    options.TimeRange_s (1,2) double = [-Inf Inf]
    options.ControllerPeriod_s (1,1) double = NaN
    options.ControllerDevice (1,1) string = "Platform_3"
    options.PlantDevice (1,1) string = "Platform_2"
    options.ControllerTask (1,1) string = "Periodic Task 2"
    options.PlantTask (1,1) string = "Periodic Task 1"
    options.Visible (1,1) string {mustBeMember(options.Visible,["on","off"])} = "on"
end
assert(isfile(sourceFile),'Recording does not exist: %s',sourceFile);
assert(all(~isnan(options.TimeRange_s)) && diff(options.TimeRange_s)>0, ...
    'TimeRange_s must be increasing, e.g. [1 6].');
assert(isnan(options.ControllerPeriod_s) || ...
    (isfinite(options.ControllerPeriod_s) && options.ControllerPeriod_s>0), ...
    'ControllerPeriod_s must be positive or NaN (unknown).');
assert(all(ismember(options.Groups,["timing","counters","solver","motion"])), ...
    'Groups must contain timing, counters, solver or motion.');
loaded = load(sourceFile);
names = fieldnames(loaded);
valid = structfun(@(v) isstruct(v) && isscalar(v) && ...
    all(isfield(v,{'X','Y'})),loaded);
assert(nnz(valid)==1,'Expected exactly one ControlDesk X/Y recording.');
R = loaded.(names{valid});
N = string({R.Y.Name}); P = string({R.Y.Path}); D = string({R.Y.Device});
base = "Simulation and RTOS/Task Information Variables/";
ctrl = base + options.ControllerTask;
plant = base + options.PlantTask;
cdev = options.ControllerDevice; pdev = options.PlantDevice;
% Keep all channel mapping in this section; never depend on fixed Y indices.
S.task = readSignal(cdev,ctrl,"Task Turnaround Time");
S.taskMax = readSignal(cdev,ctrl,"Max Task Turnaround Time");
S.runnable = readSignal(cdev,ctrl+"/nmpc_controller_new", ...
    "Turnaround Time - Runnable Function 1 [Periodic Task 1]");
S.runnableMax = readSignal(cdev,ctrl+"/nmpc_controller_new", ...
    "Max Turnaround Time - Runnable Function 1 [Periodic Task 1]");
S.overruns = readSignal(cdev,ctrl,"Overrun Count");
S.calls = readSignal(cdev,ctrl,"Task Call Counter");
S.plantTask = readSignal(pdev,plant,"Task Turnaround Time");
S.plantOverruns = readSignal(pdev,plant,"Overrun Count");
telemetry = "Model Root/telemetry_unwrapped/";
S.solver = readSignal(cdev,telemetry+"solver_time_s","Out1");
S.qp = readSignal(cdev,telemetry+"qp_time_s","Out1");
S.linearization = readSignal(cdev,telemetry+"linearization_time_s","Out1");
S.status = readSignal(cdev,telemetry+"solver_status","Out1");
S.iterations = readSignal(cdev,telemetry+"sqp_iterations","Out1");
S.cost = readSignal(cdev,telemetry+"solver_cost","Out1");
for k = 1:4
    S.("kkt"+k) = readSignal(cdev,telemetry+"kkt_residuals","Out1["+(k-1)+"]");
end
ui = "Model Root/VehicleDynamics/Plant/UserInterface/DISP_Plant/";
S.x = readSignal(pdev,ui+"Positions/Pos_x_Vehicle_CoorSys_E[m]","Out1");
S.y = readSignal(pdev,ui+"Positions/Pos_y_Vehicle_CoorSys_E[m]","Out1");
S.station = readSignal(pdev,ui+"Positions/s_Vehicle[m]","Out1");
S.speed = readSignal(pdev,ui+"Velocities/v_x_Vehicle_CoG[km|h]","Out1");
S.maneuver = readSignal(pdev, ...
    "Model Root/Environment/Maneuver/UserInterface/DISP_Plant/ManeuverState[]","Out1");
% Differences are assigned to the END of each observed interval. The first
% difference is unknown; do not count overruns from before recording started.
S.overrunIncrement = difference(S.overruns);
S.plantOverrunIncrement = difference(S.plantOverruns);
S.callIncrement = difference(S.calls);
S.recordingInterval = S.calls;
if ~isempty(S.calls.t), S.recordingInterval.y = [NaN;diff(S.calls.t)]; end
result.Signals = S;
result.Summary = summarize(S,options.TimeRange_s);
q = S.overruns;
d = zeros(0,1); previousTime = zeros(0,1);
if ~isempty(q.t)
    d = [NaN;diff(q.y)];
    previousTime = [NaN;q.t(1:end-1)];
end
keep = d>0 & inRange(q.t,options.TimeRange_s);
result.OverrunIntervals = table(previousTime(keep),q.t(keep),d(keep), ...
    'VariableNames',{'IntervalStart_s','IntervalEnd_s','AdditionalOverruns'});
result.SourceFile = sourceFile;
result.Figures = gobjects(0);
axesToLink = gobjects(0);

if ismember("timing",options.Groups)
    L = newFigure('SCALEXIO execution timing',3);
    ax = nexttile(L); hold(ax,'on');
    trace(ax,S.task,1000,'Task'); trace(ax,S.runnable,1000,'Runnable');
    trace(ax,S.solver,1000,'Solver'); trace(ax,S.qp,1000,'QP');
    if isfinite(options.ControllerPeriod_s)
        yline(ax,1000*options.ControllerPeriod_s,'k--', ...
            'DisplayName','Configured controller period');
    end
    ylabel(ax,'Duration [ms]'); title(ax,'Durations as logged; invocation alignment may differ');
    legend(ax,'Location','best');
    ax = nexttile(L); hold(ax,'on');
    trace(ax,S.taskMax,1000,'Task retained maximum');
    trace(ax,S.runnableMax,1000,'Runnable retained maximum');
    ylabel(ax,'Duration [ms]'); title(ax,'Retained maxima can predate this recording');
    legend(ax,'Location','best');
    ax = nexttile(L); trace(ax,S.plantTask,1000,'Plant task');
    ylabel(ax,'Duration [ms]'); title(ax,'Plant task turnaround');
end
if ismember("counters",options.Groups)
    L = newFigure('SCALEXIO overruns and acquisition',4);
    ax = nexttile(L); hold(ax,'on');
    trace(ax,S.overrunIncrement,1,'Controller');
    trace(ax,S.plantOverrunIncrement,1,'Plant');
    ylabel(ax,'Count'); title(ax,'Overrun increments between saved controller samples');
    legend(ax,'Location','best');
    ax = nexttile(L); trace(ax,S.recordingInterval,1000,'Recording interval');
    if numel(S.calls.t)>1
        yline(ax,1000*median(diff(S.calls.t)),'k--');
    end
    ylabel(ax,'Interval [ms]'); title(ax,'Dashed line: median acquisition interval, not task period');
    ax = nexttile(L); trace(ax,S.callIncrement,1,'Task calls');
    ylabel(ax,'Calls / saved interval'); title(ax,'Task-call-counter increments');
    ax = nexttile(L); trace(ax,S.overruns,1,'Controller cumulative overruns');
    ylabel(ax,'Counter'); title(ax,'Raw controller overrun count (includes pre-recording history)');
end
if ismember("solver",options.Groups)
    L = newFigure('SCALEXIO solver diagnostics',5);
    ax = nexttile(L); trace(ax,S.status,1,'Status'); ylabel(ax,'Status code');
    title(ax,'Raw solver status codes');
    ax = nexttile(L); trace(ax,S.iterations,1,'SQP iterations'); ylabel(ax,'Iterations');
    ax = nexttile(L); trace(ax,S.cost,1,'Cost'); ylabel(ax,'Cost');
    ax = nexttile(L); hold(ax,'on');
    labels = ["Stationarity","Equality","Inequality","Complementarity"];
    for k = 1:4
        q = S.("kkt"+k);
        q.y = max(abs(q.y),eps); % Display floor only; returned data is unchanged.
        trace(ax,q,1,labels(k));
    end
    set(ax,'YScale','log'); ylabel(ax,'Residual magnitude');
    title(ax,'Absolute KKT residuals; zeros displayed at eps'); legend(ax,'Location','best');
    ax = nexttile(L); trace(ax,S.linearization,1000,'Linearization');
    ylabel(ax,'Duration [ms]');
end
if ismember("motion",options.Groups)
    L = newFigure('SCALEXIO ego motion',4);
    ax = nexttile(L); hold(ax,'on'); trace(ax,S.x,1,'World X'); trace(ax,S.y,1,'World Y');
    ylabel(ax,'Position [m]'); legend(ax,'Location','best');
    ax = nexttile(L); trace(ax,S.station,1,'Road station'); ylabel(ax,'Station [m]');
    ax = nexttile(L); trace(ax,S.speed,1,'Speed'); ylabel(ax,'Speed [km/h]');
    ax = nexttile(L); trace(ax,S.maneuver,1,'Maneuver state'); ylabel(ax,'State code');
end
if ~isempty(axesToLink), linkaxes(axesToLink,'x'); end
fprintf('\nSampled durations within the selected recording-time range:\n');
disp(result.Summary);
fprintf('Observed intervals with controller overrun increases:\n');
disp(result.OverrunIntervals);

    function q = readSignal(device,path,name)
        idx = find(D==device & P==path & N==name);
        q = struct('t',zeros(0,1),'y',zeros(0,1),'YIndex',[], ...
            'Name',name,'Path',path,'Device',device);
        if isempty(idx)
            warning('realtime:MissingSignal','Not recorded: %s / %s (%s).',path,name,device);
            return
        end
        assert(isscalar(idx),'Ambiguous channel: %s / %s (%s).',path,name,device);
        q.t = double(R.X(R.Y(idx).XIndex).Data(:));
        q.y = double(R.Y(idx).Data(:)); q.YIndex = idx;
        assert(numel(q.t)==numel(q.y) && all(isfinite(q.t)) && all(diff(q.t)>0), ...
            'Invalid timestamps or sample count at Y(%d).',idx);
    end
    function L = newFigure(name,rows)
        fig = figure('Name',name,'NumberTitle','off','Visible',options.Visible, ...
            'Color','w','Position',[100 60 1150 850]);
        result.Figures(end+1) = fig;
        L = tiledlayout(fig,rows,1,'TileSpacing','compact','Padding','compact');
        title(L,name,'Interpreter','none');
    end
    function trace(ax,q,scale,label)
        % Insert NaNs across acquisition gaps; retain every native sample.
        t = q.t; y = q.y*scale;
        if numel(t)>1
            gaps = find(diff(t)>median(diff(t)));
            for j = flip(gaps(:).')
                t = [t(1:j);NaN;t(j+1:end)]; %#ok<AGROW>
                y = [y(1:j);NaN;y(j+1:end)]; %#ok<AGROW>
            end
        end
        plot(ax,t,y,'.-','DisplayName',label,'MarkerSize',5);
        grid(ax,'on'); xlabel(ax,'Recording time [s]');
        if isempty(q.t), title(ax,'Signal not recorded'); end
        if all(isfinite(options.TimeRange_s))
            xlim(ax,options.TimeRange_s);
        elseif ~isempty(q.t)
            limits = [max(q.t(1),options.TimeRange_s(1)), ...
                min(q.t(end),options.TimeRange_s(2))];
            if diff(limits)>0, xlim(ax,limits); end
        end
        if ~any(axesToLink==ax), axesToLink(end+1)=ax; end
    end
end

function q = difference(q)
q.y = [NaN;diff(q.y)];
if isempty(q.t), q.y=zeros(0,1); end
if any(q.y<0)
    warning('realtime:CounterReset','Counter decreased: inspect resets/wraps before interpreting increments.');
end
end
function keep = inRange(t,limits)
keep = t>=limits(1) & t<=limits(2);
end
function T = summarize(S,limits)
fields = ["plantTask","task","runnable","solver","qp","linearization"];
values = NaN(numel(fields),5);
for k = 1:numel(fields)
    q = S.(fields(k)); v = 1000*q.y(inRange(q.t,limits) & isfinite(q.y));
    values(k,1)=numel(v);
    if ~isempty(v), values(k,2:4)=[median(v),mean(v),max(v)]; end
    if ~isempty(v), values(k,5)=q.YIndex; end
end
T = array2table(values,'VariableNames',{'Samples','Median_ms','Mean_ms','SampleMax_ms','YIndex'});
T = addvars(T,fields.','Before',1,'NewVariableNames','Signal');
end

