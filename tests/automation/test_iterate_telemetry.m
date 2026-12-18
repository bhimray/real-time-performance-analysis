function tests = test_iterate_telemetry
%TEST_ITERATE_TELEMETRY Small fixtures; no solver, build or recording writes.
tests = functiontests(localfunctions);
end

function testUnpackStageAndIterationOrder(testCase)
[raw, incoming, config] = fixture();
iterates = ecu.offline_analysis.read_logged_iterates(raw, incoming, 1, config);
verifyEqual(testCase, numel(iterates), 2);
verifyEqual(testCase, iterates{1}.x{1}, [1; 2]);
verifyEqual(testCase, iterates{1}.x{3}, [5; 6]);
verifyEqual(testCase, iterates{2}.x{1}, [101; 102]);
verifyEqual(testCase, iterates{2}.lam{2}, [103; 104]);
verifyEmpty(testCase, iterates{2}.sl{3});
verifyEqual(testCase, iterates{2}.pi{2}, [103; 104]);
verifyTrue(testCase, all(cellfun(@isempty, iterates{2}.z)));
end

function testNoHistoryRemainsEmpty(testCase)
[raw, incoming, config] = fixture();
raw = rmfield(raw, 'iterateHistory');
verifyEmpty(testCase, ecu.offline_analysis.read_logged_iterates( ...
    raw, incoming, 1, config));
end

function testResetLengthPublishesNothing(testCase)
[raw, incoming, config] = fixture();
raw.iterateHistory.Length = 0;
verifyEmpty(testCase, ecu.offline_analysis.read_logged_iterates( ...
    raw, incoming, 1, config));
end

function testClockMismatchStopsImport(testCase)
[raw, incoming, config] = fixture();
raw.iterateHistory.Time_s = 1;
verifyError(testCase, ...
    @() ecu.offline_analysis.read_logged_iterates(raw, incoming, 1, config), ...
    'ecu:offline:IterateClock');
end

function testWidthMismatchStopsImport(testCase)
[raw, incoming, config] = fixture();
raw.iterateHistory.lam = zeros(5, 2);
verifyError(testCase, ...
    @() ecu.offline_analysis.read_logged_iterates(raw, incoming, 1, config), ...
    'ecu:offline:IterateLayout');
end

function testOldRecordingHasNoFabricatedHistory(testCase)
record.channelDictionary = table( ...
    "/acados_solver/S-Function", ...
    "Out26", ...
    VariableNames={'OriginalPath', 'OriginalName'});
history = ecu.scalexio_analysis.decodeIterateHistory(record, struct());
verifyFalse(testCase, history.Available);
end

function testPartialPortsAreRejected(testCase)
record.channelDictionary = table( ...
    "/acados_solver/S-Function", ...
    "Out27[0]", ...
    VariableNames={'OriginalPath', 'OriginalName'});
verifyError(testCase, ...
    @() ecu.scalexio_analysis.decodeIterateHistory(record, struct()), ...
    'ecu:RecordingIteratePorts');
end

function [raw, incoming, config] = fixture()
config = struct('N', 2);
incoming.x = repmat({zeros(2, 1)}, 3, 1);
incoming.u = repmat({zeros(1, 1)}, 2, 1);
incoming.pi = repmat({zeros(2, 1)}, 2, 1);
incoming.lam = {zeros(2, 1); zeros(2, 1); zeros(0, 1)};
incoming.sl = {zeros(1, 1); zeros(1, 1); zeros(0, 1)};
incoming.su = incoming.sl;
incoming.z = repmat({zeros(0, 1)}, 2, 1);
history = struct('Available', true, 'Time_s', 0, 'Length', 2);
for field = ["x", "u", "pi", "lam", "sl", "su"]
    width = sum(cellfun(@numel, incoming.(field)));
    history.(field) = [(1:width).', (101:100+width).'];
end
raw = struct('iterateHistory', history, 'horizon', struct('Time_s', 0));
end
