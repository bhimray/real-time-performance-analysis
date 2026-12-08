function tests = testDataPreparation
    tests = functiontests(localfunctions);
end

function testMultipleAndTruncatedWindows(testCase)
    windows = ecu.s3b.preparation.maneuverWindows((0:5).', [3;3;4;2;3;3], 3);
    verifyEqual(testCase, windows.FirstSourceRow, [1;5]);
    verifyEqual(testCase, windows.LastSourceRow, [2;6]);
    verifyEqual(testCase, windows.StopTime_s(1), 2);
    verifyTrue(testCase, isnan(windows.StopTime_s(2)));
    verifyEqual(testCase, windows.ActiveAtCaptureStart, [true;false]);
    verifyEqual(testCase, windows.ActiveAtCaptureEnd, [false;true]);
end

function testGapAndInvalidClock(testCase)
    summary = ecu.s3b.preparation.inspectClock([0;0.05;0.10;0.90;0.95], 3);
    verifyEqual(testCase, summary.GapAfterSourceRows, 3);
    verifyEqual(testCase, summary.GapDurations_s, 0.8, 'AbsTol', 1e-12);
    verifyError(testCase, @() ecu.s3b.preparation.inspectClock([0;0], 3), ...
        'ecu:s3b:Clock');
end

function testReadChannelRetainsOriginalValues(testCase)
    raw = fixture();
    signal = ecu.s3b.preparation.readChannel(raw,"/ManeuverState[]");
    verifyEqual(testCase,signal.RawValues,raw.Y(1).Data);
    verifyEqual(testCase,signal.Values,[2;3;3;4]);
end

function testNativeClockAndSourceRowsPreserved(testCase)
    raw = fixture();
    signal = ecu.s3b.preparation.readChannel(raw,"/telemetry_unwrapped/solver_time_s");
    verifyEqual(testCase,signal.Time_s,raw.X(2).Data);
    verifyEqual(testCase,signal.SourceRows,(1:3).');
end

function testAmbiguousChannelFails(testCase)
    raw = fixture();
    raw.Y(3) = raw.Y(1);
    verifyError(testCase, @() ecu.s3b.preparation.prepareRecording(raw), ...
        'ecu:s3b:ChannelIdentity');
end

function raw = fixture()
    raw.X = struct('Data', {[0;1;2;3], [0;1.2;2.2]});
    raw.Y = struct('Path', {'Plant/ManeuverState[]', ...
        'Controller/telemetry_unwrapped/solver_time_s'}, ...
        'XIndex', {1,2}, 'Data', {[2;3;3;4], [0.01;0.02;0.03]}, ...
        'Device', {'Plant','Controller'});
end
