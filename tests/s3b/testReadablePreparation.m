function tests = testReadablePreparation
    tests=functiontests(localfunctions);
end

function testFullRecordRetainsEverySampleAndType(testCase)
    raw=fixture();
    record=ecu.s3b.preparation.prepareRecording(raw);
    verifyTrue(testCase,record.verification.AllOriginalSamplesVerified);
    verifyEqual(testCase,height(record.channelDictionary),numel(raw.Y));
    for k=1:numel(raw.Y)
        d=record.channelDictionary(k,:);
        values=record.signals.(string(d.Timetable)).(string(d.SignalName));
        verifyEqual(testCase,values,raw.Y(k).Data(:));
        verifyClass(testCase,values,class(raw.Y(k).Data));
    end
    verifyEqual(testCase,record.metadata.TimeBases,raw.X);
    verifyEqual(testCase,record.metadata.Channels,rmfield(raw.Y,'Data'));
    verifyEqual(testCase,record.preparation.Status,"prepared");
    verifyEqual(testCase,record.jobTiming.JobTick,raw.Y(4).Data(:));
    verifyEqual(testCase,record.jobTiming.JobTickPrev,raw.Y(5).Data(:));
    verifyEqual(testCase,record.jobTiming.JobTickMinusPrev,ones(5,1));
    verifyEqual(testCase,record.jobTiming.UnobservedLaunchTicks(2:end),[0;1;3;3]);
end

function testStoppingIsIncludedThroughItsLastSample(testCase)
    raw=fixture();
    record=ecu.s3b.preparation.prepareRecording(raw);
    w=record.preparation.Boundaries;
    verifyEqual(testCase,[w.RunningStart_s w.StoppingStart_s w.StoppingEnd_s],[2 4 5]);
    verifyTrue(testCase,w.StoppingExitObserved);
    raw.Y(1).Data=[5 2 3 3 4 4 4 4];
    record=ecu.s3b.preparation.prepareRecording(raw);
    verifyEqual(testCase,record.preparation.Boundaries.StoppingEnd_s,7);
    verifyFalse(testCase,record.preparation.Boundaries.StoppingExitObserved);
end

function testMissingStoppingAbortsBeforeConversion(testCase)
    raw=fixture();raw.Y(1).Data=[5 2 3 3 5 5 5 5];
    verifyError(testCase,@() ecu.s3b.preparation.prepareRecording(raw),'ecu:s3b:MissingStopping');
    files=struct('folder','unused','name',{'good.mat','missing_stop.mat'});
    verifyError(testCase,@() ecu.s3b.preparation.preflightRecordings(files, ...
        'Reader',@preflightFixture),'ecu:s3b:MissingStopping');
end

function testManeuverSelectionPreservesFullSource(testCase)
    record=ecu.s3b.preparation.prepareRecording(fixture());
    view=ecu.s3b.preparation.selectTimeRange(record,'TimeMode',"maneuver");
    verifyEqual(testCase,seconds(view.maneuverState.Time),(2:5).');
    verifyEqual(testCase,view.maneuverState.State,[3;3;4;4]);
    verifyEqual(testCase,seconds(view.task2.Time),[2.5;4.5]);
    verifyEqual(testCase,view.selection.SourceRows.controller,[3;4]);
    verifyEqual(testCase,view.selection.RelativeTime_s.controller,[0.5;2.5]);
    verifyEqual(testCase,seconds(record.maneuverState.Time),(0:7).');
    verifyEqual(testCase,record.metadata.TimeBases(2).Data,[0 1 2.5 4.5 6.5]);
    verifyEqual(testCase,view.metadata.TimeBases(2).Data,[2.5 4.5]);
    verifyError(testCase,@() ecu.s3b.preparation.saveReadableRecord(view, ...
        fullfile(ecu.io.dataRoot(),"S3b","analysis")),'ecu:s3b:SelectedOutput');
end

function testTask2AndCustomOptionsUseNativeTimes(testCase)
    record=ecu.s3b.preparation.prepareRecording(fixture());
    view=ecu.s3b.preparation.selectTimeRange(record,'TimeMode',"task2");
    verifyEqual(testCase,view.selection.NativeBounds_s,[2.5 4.5]);
    verifyEqual(testCase,seconds(view.maneuverState.Time),[3;4]);
    verifyEqual(testCase,view.selection.RelativeTime_s.controller,[0;2]);
    view=ecu.s3b.preparation.selectTimeRange(record,'TimeMode',"custom",'TimeRange_s',[4 7]);
    verifyEqual(testCase,seconds(view.maneuverState.Time),(4:7).');
    whole=ecu.s3b.preparation.selectTimeRange(record,'TimeMode',"all");
    verifyEqual(testCase,whole,record);
    b=record.preparation.Task2Boundaries;
    verifyEqual(testCase,[b.BeforeTime_s b.FirstTime_s b.LastTime_s],[1 2.5 4.5]);
    verifyEqual(testCase,b.CounterAdvanceAcrossStart,3);
end

function testMissingJobTicksCannotSilentlyPrepare(testCase)
    raw=fixture();raw.Y(5)=[];
    verifyError(testCase,@() ecu.s3b.preparation.prepareRecording(raw),'ecu:s3b:ChannelIdentity');
end

function raw=preflightFixture(file)
    raw=fixture();
    if contains(file,'missing_stop')
        raw.Y(1).Data=[5 2 3 3 5 5 5 5];
    end
end

function raw=fixture()
    raw.Info=struct('RevisionMajor',1,'RevisionMinor',0,'MeasurementID','synthetic');
    raw.Description=struct('Purpose','test-only');
    x=struct('Name','','Type',0,'Data',0:7,'Unit','s','Raster','Periodic Task 1');
    raw.X=repmat(x,1,2);raw.X(2).Data=[0 1 2.5 4.5 6.5];raw.X(2).Raster='Periodic Task 2';
    y=struct('Name','Out1','Type',0,'Data',[5 2 3 3 4 4 5 5],'Unit','', ...
        'Raster','Periodic Task 1','Device','Platform_2','XIndex',1,'DownSampling',1, ...
        'Description','','DisplayIdentifier','','Path','Plant/ManeuverState[]', ...
        'Flags',0,'Min',0,'Max',0,'MinWeak',0,'MaxWeak',0);
    raw.Y=repmat(y,1,6);
    names={'Task Call Counter','jobTick','jobTick','jobTickPrev','Out1'};
    paths={'Simulation and RTOS/Task Information Variables/Periodic Task 2', ...
        'Root/controller_subsys/launch_tick_function', ...
        'Root/controller_subsys/warm_start/a6_warm_start Function', ...
        'Root/controller_subsys/warm_start/a6_warm_start Function', ...
        'Root/telemetry_unwrapped/solver_time_s'};
    values={uint32([10 11 14 18 22]),uint32([100 101 103 107 111]), ...
        uint32([100 101 103 107 111]),uint32([99 100 102 106 110]),0.001*ones(1,5)};
    for k=2:6
        raw.Y(k).Name=names{k-1};raw.Y(k).Path=paths{k-1};raw.Y(k).Data=values{k-1};
        raw.Y(k).XIndex=2;raw.Y(k).Device='Platform_3';raw.Y(k).Raster='Periodic Task 2';
    end
end

function testPreparedBoundariesNeedNoClockAlignmentGate(testCase)
    record=ecu.s3b.preparation.prepareRecording(fixture());
    verifyTrue(testCase,ecu.s3b.support.requirePrepared(record.preparation,struct('Time_s',5)));
    verifyFalse(testCase,ecu.s3b.support.requirePrepared(record.preparation,struct('Time_s',5.1)));
    verifyFalse(testCase,isfield(record.preparation,'ClockAlignmentEvidence'));
end

function testActualRecordedShiftIsNotInferredFromTickDifference(testCase)
    raw=fixture();
    raw.Y(7)=raw.Y(4);
    raw.Y(7).Name='shiftSteps';raw.Y(7).Data=uint32([1 2 1 4 8]);
    record=ecu.s3b.preparation.prepareRecording(raw);
    verifyEqual(testCase,record.jobTiming.RecordedShiftSteps,uint32([1;2;1;4;8]));
    verifyEqual(testCase,record.jobTiming.JobTickMinusPrev,ones(5,1));
end
