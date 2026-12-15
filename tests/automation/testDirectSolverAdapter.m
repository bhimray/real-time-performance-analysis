function tests = testDirectSolverAdapter
%TESTDIRECTSOLVERADAPTER Native identity and legacy/new tick compatibility.
tests = functiontests(localfunctions);
end

function testArrayUsesRecordedIndices(testCase)
record = arrayFixture();
[values, time] = ecu.scalexio_analysis.readRecordedArray( ...
    record, ...
    "Out2", ...
    "/acados_solver/S-Function", ...
    [2 1]);
verifyEqual(testCase, values, [1 2;12 13]);
verifyEqual(testCase, time, [1.000123;1.050456]);
end

function testIncompleteArrayIsRejected(testCase)
record = arrayFixture();
verifyError(testCase, @() ecu.scalexio_analysis.readRecordedArray( ...
    record, ...
    "Out2", ...
    "/acados_solver/S-Function", ...
    [3 1]), 'ecu:RecordingGrid');
end

function testMixedClocksAreRejected(testCase)
record = arrayFixture();
record.channelDictionary.XIndex(2) = 2;
verifyError(testCase, @() ecu.scalexio_analysis.readRecordedArray( ...
    record, ...
    "Out2", ...
    "/acados_solver/S-Function", ...
    [2 1]), 'ecu:RecordingArrayClocks');
end

function testLegacyTicksRemainUnchanged(testCase)
raw = tickFixture("/launch_tick_function");
ticks = ecu.s3b.preparation.readJobTiming(raw,0.05,"Platform_3");
verifyEqual(testCase, ticks.LaunchJobTick, [1;2;4]);
verifyEqual(testCase, ticks.RecordedShiftSteps, [1;1;2]);
verifyEqual(testCase, seconds(ticks.Time), [1.000123;1.050456;1.150789]);
end

function testNewLaunchPathIsSupported(testCase)
raw = tickFixture("/run_control");
ticks = ecu.s3b.preparation.readJobTiming(raw,0.05,"Platform_3");
verifyEqual(testCase, ticks.JobTickMinusPrev, [1;1;2]);
verifyEqual(testCase, ticks.LaunchJobTick, [1;2;4]);
verifyEqual(testCase, seconds(ticks.Time), [1.000123;1.050456;1.150789]);
end

function record = arrayFixture()
time = [1.000123;1.050456];
record.metadata.TimeBases = struct('Data',time);
record.signals.controller = timetable( ...
    seconds(time), ...
    [12;13], ...
    [1;2], ...
    VariableNames={'second','first'});
record.channelDictionary = table( ...
    ["Out2[1]";"Out2[0]"], ...
    repmat("/acados_solver/S-Function",2,1), ...
    ones(2,1), ...
    repmat("controller",2,1), ...
    ["second";"first"], ...
    VariableNames={'OriginalName','OriginalPath','XIndex','Timetable','SignalName'});
end

function raw = tickFixture(launchPath)
raw.X = struct('Data',[1.000123;1.050456;1.150789]);
names = ["jobTick","jobTick","jobTickPrev","shiftSteps"];
paths = [launchPath,repmat("/warm_start/a6_warm_start Function",1,3)];
values = {[1;2;4],[1;2;4],[0;1;2],[1;1;2]};
for index = 1:4
    raw.Y(index).Name = names(index);
    raw.Y(index).Path = paths(index);
    raw.Y(index).Device = "Platform_3";
    raw.Y(index).XIndex = 1;
    raw.Y(index).Data = values{index};
end
end
