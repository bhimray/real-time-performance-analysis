function tests = testDescriptorBindings
%TESTDESCRIPTORBINDINGS Synthetic source/traffic/phase tests; no solver/results.
tests = functiontests(localfunctions);
end

function testMapSelectionPreservesCustomAndLegacy(testCase)
legacy = ecu.s3b.offline_tools.descriptorSignalMap();
readable.horizon.OutputSource = "direct_sfunction";
direct = ecu.s3b.offline_tools.resolveDescriptorSignals(readable,legacy);
verifyEqual(testCase,direct.Usable.PathSuffix,"/result_handling");
verifyEqual(testCase,direct.LaunchJobTick.PathSuffix,"/run_control");
verifyEqual(testCase,direct.ResultJobTick.Name,"previousJobTick");
custom = legacy;
custom.Usable.PathSuffix = "/custom_verified_source";
verifyEqual(testCase,ecu.s3b.offline_tools.resolveDescriptorSignals(readable,custom),custom);
readable.horizon.OutputSource = "legacy";
verifyEqual(testCase,ecu.s3b.offline_tools.resolveDescriptorSignals(readable,legacy),legacy);
end

function testMeasuredSpeedsWithOneStepOffset(testCase)
[readable,record,config] = trafficFixture();
evidence = ecu.s3b.offline_tools.measuredTrafficSpeeds(readable,record,config);
verifyEqual(testCase,evidence.Values,[10 15]);
verifyEqual(testCase,evidence.Slots,[2 5]);
verifyEqual(testCase,evidence.Offset_s,0.05);
verifyTrue(testCase,contains(evidence.Source,"recorded traffic.Speed_mps"));
end

function testTrafficMismatchDoesNotGuess(testCase)
[readable,record,config] = trafficFixture();
record.P(10,1) = record.P(10,1)+1;
evidence = ecu.s3b.offline_tools.measuredTrafficSpeeds(readable,record,config);
verifyTrue(testCase,isnan(evidence.Values(1)));
verifyEqual(testCase,evidence.Values(2),15);
readable.traffic.Time_s = 3.999;
evidence = ecu.s3b.offline_tools.measuredTrafficSpeeds(readable,record,config);
verifyTrue(testCase,all(isnan(evidence.Values)));
end

function testStationaryActorAndLegacyPosition(testCase)
[readable,record,config] = trafficFixture();
readable.traffic.Speed_mps(2) = 0;
record.P(10,:) = 100;
evidence = ecu.s3b.offline_tools.measuredTrafficSpeeds(readable,record,config);
verifyEqual(testCase,evidence.Values,[0 15]);
readable.horizon.OutputSource = "legacy";
record.P(14,:) = 120;
evidence = ecu.s3b.offline_tools.measuredTrafficSpeeds(readable,record,config);
verifyEqual(testCase,evidence.Values,[0 15]);
end

function testCommandedBrakingPhase(testCase)
metadata = struct('Available',true,'BrakingStart_s',1,'BrakingEnd_s',4, ...
    'LeadAcceleration_mps2',-5);
actual = ecu.s3b.offline_tools.commandedLeadAcceleration(metadata,[0 0.999 1 2 3.999 4 5 NaN]);
verifyEqual(testCase,actual(1:7),[0 0 -5 -5 -5 0 0]);
verifyTrue(testCase,isnan(actual(8)));
metadata.Available = false;
verifyTrue(testCase,all(isnan(ecu.s3b.offline_tools.commandedLeadAcceleration(metadata,[1 2]))));
metadata.Available = true;
metadata.InitialLeadSpeed_mps = 20;
actual = ecu.s3b.offline_tools.commandedLeadAcceleration(metadata,[0 2 5 6 2],[20 15 5 0 20]);
verifyEqual(testCase,actual(1:4),[0 -5 -5 0]);
verifyTrue(testCase,isnan(actual(5))); % Braking boundary cannot be invented.
end

function testMetadataIdentityAndReadback(testCase)
folder = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
selection = struct('Recording',"F1_case_training_attempt01",'Instance',1,'SourceMode',"warm");
entry = struct('Recording',selection.Recording,'Instance',1,'Split',"training", ...
    'LeadAcceleration_mps2',-5,'BrakingStart_s',1,'BrakingEnd_s',5,'InitialLeadSpeed_mps',20, ...
    'RunManifestFile',"run.json",'RequestedInstanceFile',"request.json", ...
    'AppliedConfigurationFile',"applied.json");
manifest = struct('capture_complete',true,'output_stem',selection.Recording,'recording',"F1_case");
instance = struct('family_id',1,'instance_id',1, ...
    'obstacles',struct('acceleration_mps2',-5,'initial_speed_mps',20));
requested = struct('instance',instance,'recording',"F1_case",'split',"training",'acquisition_start',"warm");
plan = struct('recording',"F1_case",'instance',1, ...
    'lead',struct('braking_start_s',1,'braking_duration_s',4,'deceleration_mps2',5,'speed_kmh',72));
applied = struct('plan',plan,'readbacks',struct('requested',1,'actual',1));
writeJson(fullfile(folder.Folder,'run.json'),manifest);
writeJson(fullfile(folder.Folder,'request.json'),requested);
writeJson(fullfile(folder.Folder,'applied.json'),applied);
file = fullfile(folder.Folder,'index.json');
writeJson(file,struct('Recordings',entry));
metadata = ecu.s4.preparation.readSceneMetadata(selection,file,folder.Folder);
verifyTrue(testCase,metadata.Available);
verifyEqual(testCase,metadata.LeadAcceleration_mps2,-5);
applied.readbacks.actual = 2;
writeJson(fullfile(folder.Folder,'applied.json'),applied);
verifyError(testCase,@() ecu.s4.preparation.readSceneMetadata(selection,file,folder.Folder), ...
    'ecu:s4:SceneMetadata');
end

function testDirectHistoryRunAndJobValidation(testCase)
[readable,records,signals] = historyFixture();
source = ecu.s3b.offline_tools.descriptorHistorySignals(readable,records,signals);
verifyTrue(testCase,source.ClocksKnown);
verifyTrue(testCase,all(source.ValidSolve));
verifyEqual(testCase,source.Residuals,ones(3,4));
readable.solverOutputs.resultJobTick(2) = 99;
source = ecu.s3b.offline_tools.descriptorHistorySignals(readable,records,signals);
verifyFalse(testCase,source.ValidSolve(2));
verifyTrue(testCase,all(isnan(source.Residuals(2,:))));
readable.solverOutputs.resultJobTick(2) = 11;
readable.solverOutputs.resultRunId(2) = 99;
source = ecu.s3b.offline_tools.descriptorHistorySignals(readable,records,signals);
verifyFalse(testCase,source.ValidSolve(2));
end

function [readable,record,config] = trafficFixture()
config = struct('Ts',0.05);
record = struct('Time_s',4,'P',zeros(19,2));
record.P(10,:) = 100+[0.5 1];
record.P(11,:) = 0;
record.P(14,:) = 120+[0.75 1.5];
record.P(15,:) = 3.75;
readable.horizon.OutputSource = "direct_sfunction";
readable.traffic = struct('Available',true,'Time_s',4, ...
    'Active',[false true false false true], ...
    'Station_m',[NaN 100 NaN NaN 120], ...
    'Offset_m',[NaN 0 NaN NaN 3.75], ...
    'Speed_mps',[NaN 10 NaN NaN 15]);
end

function [readable,records,signals] = historyFixture()
records = struct('Time_s',{1;2;3});
names = ["usable";"previous";"launch";"cap";"run"];
readable.channelDictionary = table(names,names,names,ones(5,1),repmat("native",5,1), ...
    'VariableNames',{'OriginalName','OriginalPath','SignalName','XIndex','Timetable'});
readable.metadata.TimeBases = struct('Data',(1:3).');
readable.signals.native = array2table([[0;1;1],[0;10;11],[10;11;12],200*ones(3,1),ones(3,1)], ...
    'VariableNames',cellstr(names));
readable.horizon.OutputSource = "direct_sfunction";
readable.solverOutputs = struct('Time_s',(1:3).','resultValid',ones(1,3), ...
    'resultJobTick',10:12,'resultRunId',ones(1,3),'kkt_residuals',ones(4,3));
signals = struct('Usable',struct('SignalName',"usable"), ...
    'ResultJobTick',struct('SignalName',"previous"), ...
    'LaunchJobTick',struct('SignalName',"launch"), ...
    'Cap',struct('SignalName',"cap"),'RunId',struct('SignalName',"run"));
end

function writeJson(file,value)
handle = fopen(file,'w');
cleanup = onCleanup(@() fclose(handle));
fprintf(handle,'%s',jsonencode(value));
end
