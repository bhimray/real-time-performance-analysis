function q=panel_data(d,name)
% Histories keep recorded timestamps; forecasts use the estimated input anchor.
h=d.Horizon; p=d.Layout; r=d.Record;
q=struct('Name',string(name),'Time',d.Time,'History',[], ...
    'Forecast',[],'StageTime',h.StateStageTime_s,'Unit',"",'Title',"",'Labels',{{}}, ...
    'AxisKind',"time",'SnapshotValues',[],'PlotStyle',"line",'ResetTimes',[]);
states=["lateral","heading","speed_error","lateral_velocity","yaw_rate"];
row=find(states==name);
if ~isempty(row)
    units=["m","rad","m/s","m/s","rad/s"];
    q.History=reshape(h.X(row,1,:),[],1);
    q.Forecast=reshape(h.X(row,:,:),size(h.X,2),[]);
    q.Unit=units(row); q.Title=replace(name,'_',' ')+" (controller input snapshots)";
    q.Labels={char(name)};
elseif ismember(name,["fx","fy","mz"])
    row=find(["fx","fy","mz"]==name);
    vars=["cmd_Fx_N","cmd_Fy_N","cmd_Mz_Nm"];
    tt=r.commands; q.Time=seconds(tt.Time); q.History=tt.(vars(row));
    q.Forecast=reshape(h.U(row,:,:),size(h.U,2),[]);
    q.StageTime=h.InputStageTime_s;
    q.Unit="N"; if row==3, q.Unit="N m"; end
    q.Title=upper(name)+" request / reconstructed horizon (U0 unavailable)";
    q.Labels={char(upper(name))};
elseif ismember(name,["distance_step","distance_total"])
    tt=r.signals.plant;
    assert(ismember('ego_s_vehicle_m',tt.Properties.VariableNames),'Plant s_Vehicle was not recorded.');
    q.Time=seconds(tt.Time); s=double(tt.ego_s_vehicle_m);
    delta=[NaN;diff(s)]; decreases=delta<0;
    % A decreasing distance counter is a discontinuity, not a forward-motion
    % increment. Preserve the raw recording and leave these bars missing.
    delta(decreases)=NaN;
    q.StageTime=[]; q.Unit="m"; q.ResetTimes=q.Time(decreases);
    if name=="distance_step"
        q.History=delta; q.PlotStyle="bar";
        q.Title="Distance per plant sample (s_Vehicle increments; resets omitted)";
        q.Labels={'Distance in preceding native sample interval'};
    else
        q.History=cumsum(delta,'omitnan');
        q.Title="Cumulative distance (sum of valid s_Vehicle increments)";
        q.Labels={'Accumulated distance since recording start'};
    end
elseif name=="slack"
    q.Forecast=permute(h.ObstacleSlack,[2 3 1]);
    q.History=reshape(h.ObstacleSlack(:,1,:),2,[]).';
    q.StageTime=h.ConstraintStageTime_s; q.Unit="1";
    q.Title="Lower obstacle slack (snapshot history)"; q.Labels={'Obstacle 1','Obstacle 2'};
elseif name=="margin"
    n=numel(h.ConstraintStageTime_s); q.Forecast=NaN(n,numel(d.Time),2);
    for j=1:2
        rows=p.("obstacle"+j); g=h.P(rows,1:n,:);
        margin=((h.P(p.s,1:n,:)-g(1,:,:))./g(4,:,:)).^2+ ...
            ((h.X(1,1:n,:)-g(2,:,:))./g(3,:,:)).^2-1;
        q.Forecast(:,:,j)=reshape(margin,n,[]);
    end
    q.History=reshape(q.Forecast(1,:,:),numel(d.Time),2);
    q.StageTime=h.ConstraintStageTime_s; q.Unit="1";
    q.Title="Parameterized safety ellipse margin (>= 0 outside)";
    q.Labels={'Obstacle 1','Obstacle 2'};
elseif name=="sqp_iterations"
    tt=r.solver; q.Time=seconds(tt.Time); q.History=double(tt.solver_sqp_iterations);
    q.StageTime=[]; q.Unit="Iterations"; q.Title="SQP iterations per recorded solve"; q.Labels={'SQP iterations'};
elseif name=="residual_history"
    assert(r.solverHistory.Available,'Solver residual histories were not recorded.');
    q.AxisKind="iteration"; q.Unit="|Residual|";
    q.Title="Selected solve: residual history (valid iterates only)";
    q.Labels={'Stationarity','Equality','Inequality','Complementarity'};
elseif startsWith(name,"warm_")
    assert(d.WarmStart.Available,'Recorded solver warm-start inputs are unavailable.');
    stateNames=["lateral","heading","speed_error","lateral_velocity","yaw_rate"];
    inputNames=["fx","fy","mz"];
    key=extractAfter(name,"warm_"); row=find(stateNames==key);
    q.AxisKind="warm_start"; q.Title="Recorded warm-start input: "+replace(key,'_',' ');
    q.Labels={char(key)};
    if ~isempty(row)
        unit=["m","rad","m/s","m/s","rad/s"]; q.Unit=unit(row);
        q.SnapshotValues=reshape(d.WarmStart.X(row,:,:),size(d.WarmStart.X,2),[]);
    else
        row=find(inputNames==key); assert(isscalar(row),'Unknown warm-start panel.');
        q.Unit="N"; if row==3, q.Unit="N m"; end
        q.SnapshotValues=reshape(d.WarmStart.U(row,:,:),size(d.WarmStart.U,2),[]);
    end
elseif ismember(name,["profiler_tasks","profiler_overruns"])
    assert(d.Profiler.Available,'Set ProfilerFolder to a decoded capture with MAT comparison metadata.');
    q.AxisKind=name; q.StageTime=[]; q.Unit="Events";
    q.Title="Profiler controller task start/end (estimated MAT alignment)";
    if name=="profiler_overruns", q.Title="Profiler individual overrun events (estimated MAT alignment)"; end
elseif name=="timing"
    tt=r.solver; q.Time=seconds(tt.Time); q.History=1000*tt.solver_time_s;
    q.StageTime=[]; q.Unit="ms"; q.Title="Recorded solver duration (no task-time alignment assumed)";
    q.Labels={'Solver'};
elseif ismember(name,["qp_time","runnable_time","task_time"])
    if name=="qp_time"
        raw="Out1"; suffix="/telemetry_unwrapped/qp_time_s"; label="QP solve";
    elseif name=="runnable_time"
        raw="Turnaround Time - Runnable Function 1 [Periodic Task 1]";
        suffix="/Periodic Task 2/nmpc_controller_new"; label="Controller runnable";
    else
        raw="Task Turnaround Time"; suffix="/Periodic Task 2"; label="Controller task";
    end
    dictionary=r.channelDictionary;
    solver=find(endsWith(dictionary.OriginalPath,'/telemetry_unwrapped/solver_time_s')&dictionary.OriginalName=="Out1");
    assert(isscalar(solver),'Expected one controller solver channel.');
    match=find(dictionary.OriginalName==raw&endsWith(dictionary.OriginalPath,suffix)& ...
        dictionary.Device==dictionary.Device(solver));
    assert(isscalar(match),'Timing channel is missing or ambiguous: %s',name);
    tt=r.signals.(dictionary.Timetable(match));
    q.Time=seconds(tt.Time); q.History=1000*double(tt.(dictionary.SignalName(match)));
    q.StageTime=[]; q.Unit="ms"; q.Title=label+" duration (as logged)"; q.Labels={char(label)};
else
    error('Unknown panel: %s',name);
end
if ismember(name,["margin","slack"])
    q.History(~h.TrafficActive,:)=NaN;
    q.Forecast(:,~h.TrafficActive,:)=NaN;
end
end
