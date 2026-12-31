function tests = testPreparedDescriptorWorkflow
%TESTPREPAREDDESCRIPTORWORKFLOW Check portable inputs, cache identity and failures.
tests = functiontests(localfunctions);
end

function testOldMachinePathUsesConfiguredDataRoot(testCase)
old = "C:/Users/another_pc/project/data/S4/F1/dataset/readable/example.mat";
expected = fullfile(ecu.io.dataRoot(),"S4","F1","dataset","readable","example.mat");
actual = ecu.s4.support.dataPath(old);
verifyEqual(testCase,actual,string(java.io.File(char(expected)).getCanonicalPath()));
verifyEqual(testCase,ecu.s4.support.dataPath(actual,Relative=true), ...
    "S4/F1/dataset/readable/example.mat");
end

function testMatchingDescriptorIsReused(testCase)
folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
[descriptor,identity] = cachedFixture();
file = fullfile(folder.Folder,'descriptors.mat');
artifact = descriptor; %#ok<NASGU>
save(file,'artifact');
actual = ecu.s4.preparation.readDescriptors(file,identity);
verifyEqual(testCase,actual.Table,descriptor.Table);
end

function testChangedIdentityRequiresRecomputation(testCase)
folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
[artifact,identity] = cachedFixture();
file = fullfile(folder.Folder,'descriptors.mat');
save(file,'artifact');
identity.PreparedHash = "different-prepared-content";
verifyError(testCase,@() ecu.s4.preparation.readDescriptors(file,identity), ...
    'ecu:s4:DescriptorsStale');
end

function testMissingDescriptorRequiresDescriptorStage(testCase)
folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
[~,identity] = cachedFixture();
verifyError(testCase,@() ecu.s4.preparation.readDescriptors( ...
    fullfile(folder.Folder,'missing.mat'),identity),'ecu:s4:DescriptorsMissing');
end

function testSourceChangesAreDetectedBeforeCacheReuse(testCase)
folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
file = fullfile(folder.Folder,'readable.txt');
writeText(file,'first');
selection = struct('SourceFile',string(file),'SourceHash', ...
    string(ecu.io.fileSha256(file)),'Recording',"F1_0001_warm");
writeText(file,'other'); % Same byte count; content identity must still detect this.
verifyError(testCase,@() ecu.s4.preparation.descriptorIdentity( ...
    selection,"prepared",struct(),"unused.json"),'ecu:s4:DescriptorSourceChanged');
end

function testAllManifestRowsAppearWhenPreparationIsBlocked(testCase)
folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
prepared.Manifest = table(["warm_training";"cold_calibration"], ...
    ["training";"calibration"],VariableNames={'Recording','Split'});
prepared.Selections = {[];[]};
prepared.Issues = ["missing source";"missing source"];
prepared.PreparedHash = "synthetic-prepared";
summary = ecu.s4.preparation.runDescriptors(prepared, ...
    OutputFolder="",SceneMetadataFile="unused.json");
verifyEqual(testCase,height(summary),2);
verifyEqual(testCase,summary.Status,["blocked";"blocked"]);
verifyEqual(testCase,summary.Split,["training";"calibration"]);
verifyTrue(testCase,all(strlength(summary.Error)>0));
verifyTrue(testCase,all(summary.OutputFile == ""));
end

function testPreparedLoaderResolvesPathsWithoutRewritingFile(testCase)
folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
names = {'Instance','Split','Recording','ReadableFile','ConfigFile','InstanceFile', ...
    'FrozenEvidenceFile','SampleMapFile','DescriptorFile','RunEvidenceFile','BuildIdentity'};
manifest = table(1,"training","case", ...
    "S4/F1/dataset/readable/case.mat","","","","","","","recorded-build", ...
    VariableNames=names);
selection = struct('SourceFile',manifest.ReadableFile,'ManifestRow',manifest);
artifact = struct('Manifest',manifest,'Selections',{{selection}},'Issues',""); %#ok<NASGU>
file = fullfile(folder.Folder,'prepared_dataset.mat');
save(file,'artifact');
before = ecu.io.fileSha256(file);
loaded = ecu.s4.support.readArtifact(file);
verifyEqual(testCase,loaded.PreparedHash,string(before));
verifyEqual(testCase,loaded.Selections{1}.SourceFile, ...
    ecu.s4.support.dataPath(manifest.ReadableFile));
verifyEqual(testCase,ecu.io.fileSha256(file),before);
end

function [artifact,identity] = cachedFixture()
identity = struct('Recording',"F1_case",'Instance',1,'PreparedHash',"prepared");
rows = table("F1",1,"F1_case",9,VariableNames={'family','instance','recording','k'});
artifact = struct('Identity',identity,'Table',rows,'ColumnSets',struct(), ...
    'Availability',table());
end

function writeText(file,text)
fid = fopen(file,'w');
cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>
fprintf(fid,'%s',text);
end
