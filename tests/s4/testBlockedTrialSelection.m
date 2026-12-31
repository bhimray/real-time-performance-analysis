function tests = testBlockedTrialSelection
%TESTBLOCKEDTRIALSELECTION Exclude failed preparations without deleting evidence.
tests = functiontests(localfunctions);
end

function testEmptySelectionIsExcludedAndValidTrialRetained(testCase)
fixture = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
root = string(fixture.Folder);
record = struct('Value',42);
selection = struct('Recording',"valid",'Instance',1,'Split',"training", ...
    'Records',record,'SampleMap',table(1,VariableNames={'k'}));
prepared = struct('Selections',{{[],selection}}, ...
    'Issues',["missing stopping event";""], ...
    'Manifest',table(["blocked";"valid"],VariableNames={'Recording'}));
folder = fullfile(root,'valid','reference_mirror','sample_000001');
mkdir(folder);
activity = table("obstacle1","at_bound",VariableNames={'Name','State'});
cold = struct('Reference',struct('Metadata',struct('Rows',activity)), ...
    'ReferenceStatus',"resolved");
artifact = struct('Record',record,'Instance',1,'Recording',"valid", ...
    'Pairs',{{struct(),cold}});
save(fullfile(folder,'trial.mat'),'artifact');
original = prepared;
text = evalc('candidates = ecu.s4.preparation.listTrials(prepared,root,"reference_mirror");');
verifyTrue(testCase,contains(text,'blocked'));
verifyEqual(testCase,height(candidates),1);
verifyEqual(testCase,candidates.Recording,"valid");
verifyTrue(testCase,candidates.ColdReferenceActive);
verifyEqual(testCase,prepared,original);
end

function testAllBlockedProducesExplicitError(testCase)
prepared = struct('Selections',{{[]}},'Issues',"missing stopping event", ...
    'Manifest',table("blocked",VariableNames={'Recording'}));
verifyError(testCase,@() ecu.s4.preparation.listTrials(prepared,"unused","reference_mirror"), ...
    'ecu:s4:NoPreparedTrials');
end
