function tests = testTable1Summary
%TESTTABLE1SUMMARY Check exact quantiles, all-row denominators and missing flags.
tests = functiontests(localfunctions);
end

function testExactStatisticsExcludeCensoredCounts(testCase)
result = ecu.s4.processing.summarizeTable1(fixture(), DisplaySummary=false);
t = result.Table1A;
verifyEqual(testCase, t.WarmNeeded, [4; 2; 25; 0; 2; 2]);
verifyEqual(testCase, t.WarmNeededPlus, [4; 2; 0; 1; 2; 2]);
verifyEqual(testCase, t.ColdNeeded, [4; 2; 0; 1; 4; 4]);
verifyEqual(testCase, result.Table1B.WarmNeeded(result.Table1B.Category == "lower_bound"), "1 (25.0%)");
verifyEqual(testCase, result.Table1C.Warm(result.Table1C.Category == "Unavailable"), "1 (25.0%)");
verifyEqual(testCase, result.Table1C.Cold(result.Table1C.Category == "Unavailable"), "2 (50.0%)");
end

function testNoHitReasonsFollowA95(testCase)
labels = fixture();
result = ecu.s4.processing.summarizeTable1(labels, DisplaySummary=false);
t = result.Table1B(result.Table1B.Section == "No-hit reason", :);
verifyEqual(testCase, t.Category, ...
    ["limit60"; "stopped_converged"; "stopped_min_step"; "stopped_failed"]);
verifyEqual(testCase, t.WarmNeeded, ["1 (25.0%)"; "0 (0.0%)"; "0 (0.0%)"; "0 (0.0%)"]);
verifyFalse(testCase, any(t.Category == "None recorded"));
labels.no_hit_reason(3) = "";
result = ecu.s4.processing.summarizeTable1(labels, DisplaySummary=false);
t = result.Table1B;
verifyEqual(testCase, t.WarmNeeded(t.Category == "Missing lower-bound reason"), "1 (25.0%)");
end

function testCohortFilterAndLog(testCase)
labels = fixture();
log = evalc('result = ecu.s4.processing.summarizeTable1(labels, Cohort="training");');
verifyEqual(testCase, result.Table1A.WarmNeeded(1), 2);
verifyTrue(testCase, all(result.Table1A.Cohort == "training"));
verifyTrue(testCase, contains(log, 'Table 1A:'));
verifyTrue(testCase, contains(log, 'Table 1B:'));
verifyTrue(testCase, contains(log, 'Table 1C:'));
end

function testFamiliesNotPooledAndAbsentStartIsExplicit(testCase)
labels = fixture();
other = labels;
other.family(:) = "F2";
result = ecu.s4.processing.summarizeTable1([labels; other], DisplaySummary=false);
verifyEqual(testCase, height(result.Table1A), 12);
verifyEqual(testCase, result.Table1A.WarmNeeded([1 7]), [4; 4]);
result = ecu.s4.processing.summarizeTable1(labels(1:4, :), DisplaySummary=false);
verifyTrue(testCase, isnan(result.Table1A.ColdNeeded(3)));
verifyEqual(testCase, result.Table1B.ColdNeeded(1), "0 (n/a)");
end

function labels = fixture()
labels = table(repmat("F1", 8, 1), repmat(["training"; "training"; "calibration"; "calibration"], 2, 1), ...
    [repmat("warm", 4, 1); repmat("cold", 4, 1)], [0; 2; 60; NaN; 1; 4; 60; NaN], ...
    [1; 2; 60; NaN; 1; 4; 60; NaN], ...
    repmat(["exact"; "exact"; "lower_bound"; "unresolved"], 2, 1), ...
    repmat(["exact"; "exact"; "lower_bound"; "unresolved"], 2, 1), ...
    repmat([""; ""; "limit60"; ""], 2, 1), repmat([""; ""; "limit60"; ""], 2, 1), ...
    repmat(["same"; "same"; "by_continuation"; "not_established"], 2, 1), ...
    [0; 1; NaN; 0; 0; NaN; 1; NaN], ...
    VariableNames={'family', 'split', 'start', 'l_needed', 'l_needed_plus', ...
    'l_needed_status', 'l_needed_plus_status', 'no_hit_reason', 'no_hit_reason_plus', 'branch', 'basin_flag'});
end
