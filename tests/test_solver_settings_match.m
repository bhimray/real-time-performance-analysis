function tests = test_solver_settings_match
%TEST_SOLVER_SETTINGS_MATCH Synthetic cache compatibility; no solver execution.
tests = functiontests(localfunctions);
end

function testLegacyExtrasAndLoaderChange(testCase)
[previous, current] = fixture();
previous.SourceFiles(end + 1) = "src/+ecu/+model/asm_speed_error.m";
previous.SourceText(end + 1) = "unrelated ASM helper";
previous.Format = "named_solver_settings_v1";
current.SourceText(1) = replace(current.SourceText(1), "old cache check", "new cache check");
[matches, reason] = ecu.offline_analysis.solver_settings_match(previous, current);
verifyTrue(testCase, matches);
verifyEqual(testCase, reason, "");
end

function testGenerationChangesReject(testCase)
[previous, current] = fixture();
current.SourceText(2) = "changed OCP equations";
verifyFalse(testCase, ecu.offline_analysis.solver_settings_match(previous, current));
[previous, current] = fixture();
current.SourceText(1) = replace(current.SourceText(1), "build solver", "changed profile");
verifyFalse(testCase, ecu.offline_analysis.solver_settings_match(previous, current));
[previous, current] = fixture();
current.SourceText(1) = replace(current.SourceText(1), "config setup", "changed setup");
verifyFalse(testCase, ecu.offline_analysis.solver_settings_match(previous, current));
end

function testConfigurationAndEnvironmentReject(testCase)
[previous, current] = fixture();
current.Configuration.N = 41;
verifyFalse(testCase, ecu.offline_analysis.solver_settings_match(previous, current));
[previous, current] = fixture();
current.Environment.matlab = "different version";
verifyFalse(testCase, ecu.offline_analysis.solver_settings_match(previous, current));
end

function testMissingDependencyRejects(testCase)
[previous, current] = fixture();
previous.SourceFiles(2) = [];
previous.SourceText(2) = [];
verifyFalse(testCase, ecu.offline_analysis.solver_settings_match(previous, current));
end

function testMalformedRecordsReject(testCase)
[previous, current] = fixture();
previous.SourceFiles(2) = previous.SourceFiles(1);
verifyFalse(testCase, ecu.offline_analysis.solver_settings_match(previous, current));
[previous, current] = fixture();
previous.SourceText(2) = [];
verifyFalse(testCase, ecu.offline_analysis.solver_settings_match(previous, current));
[previous, current] = fixture();
previous.Format = "unknown";
verifyFalse(testCase, ecu.offline_analysis.solver_settings_match(previous, current));
[previous, current] = fixture();
previous.SourceText(1) = "missing cache section markers";
verifyFalse(testCase, ecu.offline_analysis.solver_settings_match(previous, current));
end

function [previous, current] = fixture()
source = "config setup" + newline + ...
    "% Reuse the compiled solver when the completed build is available." + newline + ...
    "old cache check" + newline + ...
    "% Build using the standard controller model." + newline + "build solver";
current = struct( ...
    'Format', "named_solver_settings_v2", ...
    'Configuration', struct('N', 40), ...
    'Environment', struct('matlab', "R2026a"), ...
    'SourceFiles', ["src/+ecu/+offline_analysis/create_solver.m"; "ocp.m"], ...
    'SourceText', [source; "OCP equations"]);
previous = current;
end
