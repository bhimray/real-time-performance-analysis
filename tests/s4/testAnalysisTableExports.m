function tests = testAnalysisTableExports
%TESTANALYSISTABLEEXPORTS Validate export destinations without writing results.
tests = functiontests(localfunctions);
end

function testCampaignUsesExistingNamingConvention(testCase)
root = fullfile(ecu.io.dataRoot(),'S4','F1','analysis');
folder = ecu.s4.preparation.analysisTableFolder(root,["F1_0002_warm","F1_0001_cold"]);
expected = fullfile(root,'F1_0001_cold_to_F1_0002_warm_2_recordings','run_write_tables');
expected = string(java.io.File(char(expected)).getCanonicalPath());
verifyEqual(testCase,folder,expected);
end

function testSingleRecordingAndOrderAreStable(testCase)
root = fullfile(ecu.io.dataRoot(),'S4','F1','analysis');
one = ecu.s4.preparation.analysisTableFolder(root,"F1_0001_warm");
verifyTrue(testCase,endsWith(one,fullfile('F1_0001_warm','run_write_tables')));
forward = ecu.s4.preparation.analysisTableFolder(root,["F1_b","F1_a"]);
reverse = ecu.s4.preparation.analysisTableFolder(root,["F1_a","F1_b"]);
verifyEqual(testCase,forward,reverse);
end

function testDatasetRawAndSiblingRootsAreRejected(testCase)
root = fullfile(ecu.io.dataRoot(),'S4','F1');
for folder = [fullfile(root,'dataset'),fullfile(root,'MeasurementData'), ...
        fullfile(root,'analysis_backup'),fullfile(root,'analysis','..','dataset')]
    verifyError( ...
        testCase, ...
        @() ecu.s4.preparation.analysisTableFolder(folder,"F1_a"), ...
        'ecu:s4:AssemblyTableRoot');
end
end

function testInvalidRecordingNamesAreRejected(testCase)
root = fullfile(ecu.io.dataRoot(),'S4','F1','analysis');
for name = ["","../raw","F1/a",string(missing)]
    verifyError( ...
        testCase, ...
        @() ecu.s4.preparation.analysisTableFolder(root,name), ...
        'ecu:s4:AssemblyRecordings');
end
verifyError( ...
    testCase, ...
    @() ecu.s4.preparation.analysisTableFolder(root,strings(0,1)), ...
    'ecu:s4:AssemblyRecordings');
end
