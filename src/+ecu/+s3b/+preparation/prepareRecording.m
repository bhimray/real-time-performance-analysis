function record = prepareRecording(input, options)
    %PREPARERECORDING Prepare the full readable record; selection and saving are separate.
    arguments
        input
        options.RunningState (1,1) double = 3
        options.StoppingState (1,1) double = 4
        options.ControllerPeriod_s (1,1) double {mustBePositive,mustBeFinite} = 0.05
        options.ControllerDevice (1,1) string = "Platform_3"
    end
    [raw,sourceVariable]=ecu.s3b.preparation.readRecording(input);
    maneuver=ecu.s3b.preparation.readChannel(raw,"/ManeuverState[]");
    intervals=ecu.s3b.preparation.maneuverIntervals(maneuver.Time_s,maneuver.Values, ...
        options.RunningState,options.StoppingState);
    [taskBounds,counter]=ecu.s3b.preparation.task2Boundaries(raw,intervals,options.ControllerDevice);
    [ticks,tickIdentity]=ecu.s3b.preparation.readJobTiming(raw, ...
        options.ControllerPeriod_s,options.ControllerDevice);
    sourceFile="";
    if ~isstruct(input)
        sourceFile=string(input);
    end
    record=ecu.scalexio_analysis.convertRaw(raw,SourceFile=sourceFile, ...
        SourceVariable=sourceVariable,PredictionStep_s=options.ControllerPeriod_s);
    record.maneuverState=timetable(seconds(maneuver.Time_s),maneuver.RawValues, ...
        maneuver.SourceRows,'VariableNames',{'State','SourceRow'});
    record.maneuverState.Properties.DimensionNames{1}='Time';
    record.task2=counter;
    record.jobTiming=ticks;
    record.preparation=struct('SchemaVersion',2,'Status',"prepared", ...
        'RunningState',options.RunningState,'StoppingState',options.StoppingState, ...
        'ControllerPeriod_s',options.ControllerPeriod_s,'Boundaries',intervals, ...
        'Task2Boundaries',taskBounds,'JobTickSources',tickIdentity, ...
        'Note',"All original samples retained. Tick differences are not proof of skipped execution or the applied warm-start shift.");
end
