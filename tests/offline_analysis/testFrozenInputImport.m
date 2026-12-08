function tests=testFrozenInputImport
    tests=functiontests(localfunctions);
end

function testInputOnlyImportRetainsValuesAndMissingOutputs(testCase)
    [raw,cfg]=fixture();
    raw.selection.SourceRows.controller=[30;31;32];
    data=ecu.offline_analysis.import_data(raw,cfg);
    verifyEqual(testCase,[data.Records.Index],[30 31 32]);
    verifyEqual(testCase,[data.Records.Time_s].',raw.metadata.TimeBases(1).Data);
    verifyEqual(testCase,data.Records(1).X0,(1:5).');
    verifyEqual(testCase,data.Records(1).LowerBounds,zeros(5,40));
    verifyEqual(testCase,data.Records(1).UpperBounds,ones(5,40));
    verifyTrue(testCase,all(isnan(data.Records(1).RecordedX),'all'));
    verifyTrue(testCase,all(isnan(data.Records(1).RecordedU),'all'));
end

function testMissingInputGridIsRejected(testCase)
    [raw,cfg]=fixture();
    raw.channelDictionary(1,:)=[];
    verifyError(testCase,@() ecu.offline_analysis.import_data(raw,cfg),'ecu:offline:MissingGrid');
end

function testExactOriginalClockRejectsSubMillisecondMismatch(testCase)
    [raw,cfg]=fixture();
    raw.metadata.TimeBases(2).Data=raw.metadata.TimeBases(1).Data+1e-4;
    diag=raw.channelDictionary.SignalName=="solver_time_s";
    raw.channelDictionary.XIndex(diag)=2;
    verifyError(testCase,@() ecu.offline_analysis.read_frozen_inputs(raw,cfg), ...
        'ecu:offline:DiagnosticClock');
end

function testExistingReturnedPredictionBranchStillWorks(testCase)
    [raw,cfg]=fixture();
    h=ecu.offline_analysis.read_frozen_inputs(raw,cfg);
    h.Available=true;h.X=ones(5,41,3);h.U=2*ones(3,40,3);
    raw.horizon=h;
    data=ecu.offline_analysis.import_data(raw,cfg);
    verifyTrue(testCase,all(isnan(data.Records(1).RecordedX(:,1))));
    verifyEqual(testCase,data.Records(1).RecordedX(:,2:end),ones(5,40));
    verifyEqual(testCase,data.Records(1).RecordedU,2*ones(3,40));
end

function [raw,cfg]=fixture()
    cfg=struct('nx',5,'nu',3,'np',19,'N',40);
    time=[1.448277125;1.498279321;1.548281159];
    bases=["solverInputs.lbx_0","solverInputs.ubx_0","solverInputs.parameter_traj", ...
        "solverInputs.x_init","solverInputs.u_init","solverInputs.lh_0", ...
        "solverInputs.uh_0","solverInputs.lh","solverInputs.uh"];
    width=[5 5 779 205 120 5 5 195 195];
    names=strings(sum(width),1);values=zeros(3,sum(width));offset=0;
    for k=1:numel(bases)
        rows=offset+(1:width(k));
        names(rows)=bases(k)+"["+string((0:width(k)-1).')+"]";
        if k<=2, values(:,rows)=repmat(1:5,3,1); end
        if k==7 || k==9, values(:,rows)=1; end
        offset=offset+width(k);
    end
    columns="v"+string((1:numel(names)).');
    path=repmat("Root/assemble_problem",numel(names),1);
    diag=["solver_status","solver_cost","solver_sqp_iterations","solver_time_s","solver_qp_time_s"].';
    names=[names;repmat("Out1",5,1)];columns=[columns;diag];
    path=[path;"Root/telemetry_unwrapped/"+erase(diag,"solver_")];
    path(end-1)="Root/telemetry_unwrapped/solver_time_s";
    values=[values,zeros(3,1),ones(3,1),ones(3,1),0.01*ones(3,1),0.005*ones(3,1)];
    raw.signals.controller=array2timetable(values,'RowTimes',seconds(time), ...
        'VariableNames',cellstr(columns));
    raw.metadata.TimeBases=struct('Data',time);
    raw.channelDictionary=table(names,path,columns,ones(numel(names),1), ...
        repmat("controller",numel(names),1),'VariableNames', ...
        {'OriginalName','OriginalPath','SignalName','XIndex','Timetable'});
    raw.solver=raw.signals.controller(:,cellstr(diag));
    raw.horizon=struct('Available',false);
    raw.solverHistory=struct('Available',false);
    raw.sourceFile="synthetic_record.mat";
end
