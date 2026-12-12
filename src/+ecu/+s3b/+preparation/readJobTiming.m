function [ticks, identity] = readJobTiming(raw, period, device)
    %READJOBTIMING Expose exact launch/warm ticks and transparent arithmetic diagnostics.
    launch=ecu.s3b.preparation.readChannel(raw,"/launch_tick_function",Name="jobTick",Device=device);
    warm=ecu.s3b.preparation.readChannel(raw,"/warm_start/a6_warm_start Function",Name="jobTick",Device=device);
    previous=ecu.s3b.preparation.readChannel(raw,"/warm_start/a6_warm_start Function",Name="jobTickPrev",Device=device);

    assert(isequal(launch.Time_s,warm.Time_s,previous.Time_s), ...
        'ecu:s3b:JobTickClock','Job-tick channels must use identical recorded timestamps.');

    delta=warm.Values-previous.Values;
    advance=[NaN;diff(launch.Values)];
    unobserved=NaN(size(advance)); valid=isfinite(advance) & advance>=1 & advance==fix(advance);
    unobserved(valid)=advance(valid)-1;
    ticks=timetable(seconds(launch.Time_s),launch.RawValues,warm.RawValues,previous.RawValues, ...
        launch.SourceRows,delta,advance,unobserved,launch.Values*period, ...
        delta<0 | advance<0,'VariableNames',{'LaunchJobTick','JobTick','JobTickPrev', ...
        'SourceRow','JobTickMinusPrev','ObservedLaunchAdvance','UnobservedLaunchTicks', ...
        'NominalTickTime_s','CounterResetObserved'});
    ticks.Properties.DimensionNames{1}='Time';
    hasShift=string({raw.Y.Name})=="shiftSteps" & ...
        endsWith(string({raw.Y.Path}),"/warm_start/a6_warm_start Function");
    if any(hasShift)
        shift=ecu.s3b.preparation.readChannel(raw,"/warm_start/a6_warm_start Function", ...
            Name="shiftSteps",Device=device);

        assert(isequal(shift.Time_s,launch.Time_s),'ecu:s3b:JobTickClock','Recorded shift clock differs.');

        ticks.RecordedShiftSteps=shift.RawValues;
    end
    identity=table([launch.YIndex;warm.YIndex;previous.YIndex], ...
        [launch.Path;warm.Path;previous.Path], ...
        'VariableNames',{'YIndex','OriginalPath'});
end
