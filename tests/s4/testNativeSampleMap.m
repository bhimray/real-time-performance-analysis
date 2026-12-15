function tests = testNativeSampleMap
%TESTNATIVESAMPLEMAP Preserve native time, job gaps and result validity.
tests = functiontests(localfunctions);
end

function testNativeClockIsPreserved(testCase)
[record, records] = fixture();
map = ecu.s4.preparation.directSampleMap(record,records);
verifyEqual(testCase,map.k,[1;2]);
verifyEqual(testCase,map.RecordIndex,[2;3]);
verifyEqual(testCase,map.NativeTime_s,record.solverOutputs.Time_s(2:3));
end

function testInvalidResultsAreNotSelected(testCase)
[record, records] = fixture();
record.solverOutputs.resultValid(2) = 0;
map = ecu.s4.preparation.directSampleMap(record,records);
verifyEqual(testCase,map.k,2);
verifyEqual(testCase,map.RecordIndex,3);
end

function testJobGapsAreNotFilled(testCase)
[record, records] = fixture();
record.solverOutputs.resultJobTick(3) = 9;
record.signals.controller.tick(3) = 9;
map = ecu.s4.preparation.directSampleMap(record,records);
verifyEqual(testCase,map.k,[1;9]);
verifyEqual(testCase,map.RecordIndex,[2;3]);
end

function testMismatchedJobsAreRejected(testCase)
[record, records] = fixture();
record.solverOutputs.resultJobTick(3) = 9;
verifyError(testCase,@() ecu.s4.preparation.directSampleMap(record,records), ...
    'ecu:s4:SampleMapJob');
end

function testMultipleRunsAreRejected(testCase)
[record, records] = fixture();
record.solverOutputs.resultRunId(3) = 2;
verifyError(testCase,@() ecu.s4.preparation.directSampleMap(record,records), ...
    'ecu:s4:SampleMapJob');
end

function [record, records] = fixture()
time = [1.000123;1.050456;1.150789];
record.horizon.OutputSource = "direct_sfunction";
record.solverOutputs.Available = true;
record.solverOutputs.Time_s = time;
record.solverOutputs.resultJobTick = [0 1 2];
record.solverOutputs.resultRunId = [1 1 1];
record.solverOutputs.resultValid = [1 1 1];
record.metadata.TimeBases = struct('Data',time);
record.signals.controller = timetable(seconds(time),[0;1;2],VariableNames={'tick'});
record.channelDictionary = table( ...
    "jobTick", ...
    "/run_control", ...
    1, ...
    "controller", ...
    "tick", ...
    VariableNames={'OriginalName','OriginalPath','XIndex','Timetable','SignalName'});
record.preparation.JobTickSources = table("/run_control",VariableNames={'OriginalPath'});
record.preparation.Boundaries = table( ...
    1, ...
    2, ...
    VariableNames={'RunningStart_s','StoppingStart_s'});
records = repmat(struct('Index',0,'Time_s',0),3,1);
for index = 1:3
    records(index).Index = index;
    records(index).Time_s = time(index);
end
end
