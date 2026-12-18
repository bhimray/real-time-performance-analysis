%RUN_SCALEXIO_REFERENCE_ANALYSIS A9.2 reference workflow for the five-state OCP.
% Full run: no caller variables needed. Compilation occurs only for new builds.
projectRoot=fileparts(fileparts(fileparts(mfilename('fullpath'))));
addpath(fullfile(projectRoot,'src'),fullfile(projectRoot,'scripts','offline_analysis'));
file=fullfile(ecu.io.legacyResults(string(projectRoot)),'SCALEXIO','rec1_012_readable','record_readable.mat');
manifest=jsondecode(fileread(fullfile(projectRoot,'buildSCALEXIO','build_manifest.json')));
config=manifest.config;
sampleIndices=42;
start="warm";
% Choose ONE variant for a coverage study; do not switch per record.
% The campaign-wide MIRROR/PROJECT selection is NOT claimed by this script.
referenceProfile="reference_mirror"; % or "reference_project"
data=ecu.offline_analysis.import_data(file,config);
onlineSolver=ecu.offline_analysis.create_solver(config,projectRoot,"online");
referenceSolver=ecu.offline_analysis.create_solver(config,projectRoot,referenceProfile);
references=cell(numel(sampleIndices),1);
for position=1:numel(sampleIndices)
    sample=sampleIndices(position);
    references{position}=ecu.offline_analysis.reference_for( ...
        data.Records(sample),start,onlineSolver,referenceSolver,config);
    fprintf('Sample %d | %s | %s | branch %s\n',sample, ...
        references{position}.ReferenceStatus,references{position}.Route,references{position}.Branch);
end
sourceFile=string(file);
outputFolder=fullfile(ecu.io.runDirectory("S3b", "scalexio-reference"), "processed");
if ~isfolder(outputFolder), mkdir(outputFolder); end
[~,recordingName]=fileparts(fileparts(file));
outputFile=fullfile(outputFolder,string(recordingName)+"_"+referenceProfile+"_references.mat");
save(outputFile,'references','sampleIndices','start','referenceProfile','sourceFile','config','-v7.3');
fprintf('Saved reference results: %s\n',outputFile);
