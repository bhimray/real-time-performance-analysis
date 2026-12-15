function tests = testOptionalRunTraces
%TESTOPTIONALRUNTRACES Synthetic validation; no recordings, solver or saved plots.
tests = functiontests(localfunctions);
end

function testUnavailableTrace(testCase)
[valid,reason] = ecu.s4.plotting.validateRunTrace([]);
verifyFalse(testCase,valid);
verifyTrue(testCase,contains(reason,"No saved run trace"));
end

function testMalformedTrace(testCase)
for trace = {1,"not a trace",struct('Time_s',1)}
    [valid,reason] = ecu.s4.plotting.validateRunTrace(trace{1});
    verifyFalse(testCase,valid);
    verifyTrue(testCase,contains(reason,"Invalid run trace"));
end
end

function testValidStructAndTable(testCase)
trace = fixtureTrace();
[valid,reason] = ecu.s4.plotting.validateRunTrace(trace);
verifyTrue(testCase,valid);
verifyEqual(testCase,reason,"");
trace = struct2table(trace);
verifyTrue(testCase,ecu.s4.plotting.validateRunTrace(trace));
end

function testInvalidRowsAndNonfiniteEvidence(testCase)
for mode = 1:4
    trace = fixtureTrace();
    switch mode
        case 1
            trace.Iterations = [1;2];
        case 2
            trace.ActivityState(2,1) = NaN;
        case 3
            trace.Time_s = [0;0;0.1];
        case 4
            trace.ActivityState = [1 2 3];
    end
    [valid,reason] = ecu.s4.plotting.validateRunTrace(trace);
    verifyFalse(testCase,valid);
    verifyTrue(testCase,contains(reason,"Invalid run trace"));
end
end

function testMixedMissingAndValidTracesDoNotBlockOtherPlots(testCase)
visibility = get(groot,'DefaultFigureVisible');
before = findall(groot,'Type','figure');
cleanup = onCleanup(@() cleanupFigures(before,visibility));
set(groot,'DefaultFigureVisible','off');
labels = table( ...
    [1;1], ...
    ["synthetic";"synthetic"], ...
    [1;1], ...
    ["warm";"cold"], ...
    [1;2], ...
    ["exact";"exact"], ...
    VariableNames={'instance','recording','k','start','l_needed','l_needed_status'});
for iteration = 0:60
    labels.("eps_"+iteration) = repmat(0.5^iteration,2,1);
end
descriptors = table( ...
    1, ...
    "synthetic", ...
    1, ...
    20, ...
    1, ...
    0, ...
    0.1, ...
    VariableNames={'instance','recording','k','vx_mps','obstacle1_distance', ...
    'current_noninactive_count','prediction_error_norm'});
dataset = struct('Labels',labels,'Descriptors',descriptors, ...
    'Traces',{{[],fixtureTrace()}});
figures = ecu.s4.plotting.plotProcessing(dataset);
verifyEqual(testCase,numel(figures),5);
verifyTrue(testCase,all(isgraphics(figures)));
messages = findall(figures(end),'Type','text');
verifyTrue(testCase,any(contains(string({messages.String}),"No saved run trace")));
lines = findall(figures(end),'Type','line');
verifyEqual(testCase,numel(lines),1);
verifyEqual(testCase,lines.YData,[1 2 3]);
end

function trace = fixtureTrace()
trace = struct('Time_s',[0;0.05;0.1],'Iterations',[1;2;3], ...
    'ActivityState',[0;1;1]);
end

function cleanupFigures(before,visibility)
created = setdiff(findall(groot,'Type','figure'),before);
delete(created);
set(groot,'DefaultFigureVisible',visibility);
end
