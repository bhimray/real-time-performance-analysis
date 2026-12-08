function h = read_frozen_inputs(raw, config)
    %READ_FROZEN_INPUTS Decode actual solver inputs without requiring returned X/U.
    N=config.N;
    [x0,time]=ecu.offline_analysis.read_recorded_grid(raw,"solverInputs.lbx_0",5,1);
    [upper,t]=ecu.offline_analysis.read_recorded_grid(raw,"solverInputs.ubx_0",5,1);

    assert(isequal(time,t) && isequaln(x0,upper),'ecu:offline:LaunchBounds', ...
        'Logged launch equality bounds differ or use different clocks.');

    [p,t]=ecu.offline_analysis.read_recorded_grid(raw,"solverInputs.parameter_traj",config.np,N+1);
    assert(isequal(time,t),'ecu:offline:InputClock','Parameter input clock differs.');

    [lower0,t]=ecu.offline_analysis.read_recorded_grid(raw,"solverInputs.lh_0",5,1);
    assert(isequal(time,t),'ecu:offline:InputClock','Stage-zero lower-bound clock differs.');

    [upper0,t]=ecu.offline_analysis.read_recorded_grid(raw,"solverInputs.uh_0",5,1);
    assert(isequal(time,t),'ecu:offline:InputClock','Stage-zero upper-bound clock differs.');

    [lower,t]=ecu.offline_analysis.read_recorded_grid(raw,"solverInputs.lh",5,N-1);
    assert(isequal(time,t),'ecu:offline:InputClock','Path lower-bound clock differs.');

    [upperPath,t]=ecu.offline_analysis.read_recorded_grid(raw,"solverInputs.uh",5,N-1);
    assert(isequal(time,t),'ecu:offline:InputClock','Path upper-bound clock differs.');

    n=numel(time);
    h=struct('Time_s',time,'X0',reshape(x0,5,n),'P',p, ...
        'ConstraintLower',cat(2,lower0,lower),'ConstraintUpper',cat(2,upper0,upperPath), ...
        'X',NaN(5,N+1,n),'U',NaN(config.nu,N,n), ...
        'LowerSlack',NaN(5,N,n),'UpperSlack',NaN(5,N,n), ...
        'SolverStatus',raw.solver.solver_status,'SolverCost',raw.solver.solver_cost, ...
        'EstimatedInputTime_s',time-raw.solver.solver_time_s, ...
        'ReturnedPredictionsAvailable',false);

    d=raw.channelDictionary;
    diagnostic=find(string(d.SignalName)=="solver_time_s");

    assert(isscalar(diagnostic) && ...
        isequal(time,double(raw.metadata.TimeBases(d.XIndex(diagnostic)).Data(:))), ...
        'ecu:offline:DiagnosticClock','Solver diagnostic native clock differs from frozen inputs.');

    if any(endsWith(string(raw.channelDictionary.OriginalPath),"/telemetry_unwrapped/slack_values"))
        [slack,t]=ecu.offline_analysis.read_recorded_grid(raw,"Out1",10,N, ...
            PathSuffix="/telemetry_unwrapped/slack_values");

        assert(isequal(time,t),'ecu:offline:OutputClock','Returned slack clock differs.');

        h.LowerSlack=slack(1:5,:,:); h.UpperSlack=slack(6:10,:,:);
    end
end
