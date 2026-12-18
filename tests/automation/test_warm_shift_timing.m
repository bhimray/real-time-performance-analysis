function tests = test_warm_shift_timing
%TEST_WARM_SHIFT_TIMING Check conservative shift estimation without a solver.
tests = functiontests(localfunctions);
end

function testPeriodBoundaries(testCase)
times = [0, 0.049, 0.05, 0.051, 0.10, 0.11, 0.15];
expected = [1, 1, 1, 2, 2, 3, 3];
for index = 1:numel(times)
    actual = ecu.control.warm_shift_steps(1, times(index), 0.05);
    verifyEqual(testCase, actual, expected(index));
end
end

function testMeasuredJumpIsNotDoubleCounted(testCase)
verifyEqual(testCase, ecu.control.warm_shift_steps(4, 0.11, 0.05), 4);
verifyEqual(testCase, ecu.control.warm_shift_steps(2, 0.16, 0.05), 4);
end

function testInvalidTimeLeavesTicksAlone(testCase)
for duration = [NaN, Inf, -Inf, -0.1]
    verifyEqual(testCase, ecu.control.warm_shift_steps(1, duration, 0.05), 1);
end
end

function testTimingStaysWithSavedPlan(testCase)
clear ecu.control.run_warm_start
[x, u, pi, lam, slacks, launch] = fixture();
ecu.control.run_warm_start(x, u, pi, lam, slacks, ...
    false, uint32(0), launch, uint32(0), u, true, true, true, 0);
[xGuess, ~, shift, ~, ~, ~, tick, previous] = ...
    ecu.control.run_warm_start(x, u, pi, lam, slacks, ...
    true, uint32(0), launch, uint32(1), u, true, false, false, 0.12);
verifyEqual(testCase, shift, 3);
verifyEqual(testCase, xGuess(:, 1), launch);
verifyEqual(testCase, xGuess(1, 2), 4);
verifyEqual(testCase, tick, uint32(1));
verifyEqual(testCase, previous, uint32(0));
[~, ~, shift] = ecu.control.run_warm_start(x, u, pi, lam, slacks, ...
    false, uint32(1), launch, uint32(2), u, true, false, false, 0.50);
verifyEqual(testCase, shift, 3);
[~, ~, shift] = ecu.control.run_warm_start(x, u, pi, lam, slacks, ...
    false, uint32(1), launch, uint32(4), u, true, false, false, 0.50);
verifyEqual(testCase, shift, 4);
clear ecu.control.run_warm_start
end

function testLegacyCallAndReset(testCase)
clear ecu.control.run_warm_start
[x, u, pi, lam, slacks, launch] = fixture();
[~, ~, shift] = ecu.control.run_warm_start(x, u, pi, lam, slacks, ...
    false, uint32(0), launch, uint32(0), u, true, true, true);
verifyEqual(testCase, shift, 0);
[~, ~, shift] = ecu.control.run_warm_start(x, u, pi, lam, slacks, ...
    true, uint32(0), launch, uint32(1), u, true, false, false);
verifyEqual(testCase, shift, 1);
[~, ~, shift] = ecu.control.run_warm_start(x, u, pi, lam, slacks, ...
    true, uint32(0), launch, uint32(2), u, true, true, true, 0.9);
verifyEqual(testCase, shift, 0);
clear ecu.control.run_warm_start
end

function [x, u, pi, lam, slacks, launch] = fixture()
x = repmat(0:40, 5, 1);
u = zeros(3, 40);
pi = zeros(5, 40);
lam = zeros(1050, 1);
slacks = zeros(10, 40);
launch = zeros(5, 1);
end
