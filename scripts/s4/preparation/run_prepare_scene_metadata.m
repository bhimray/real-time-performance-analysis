%% Build the full manifest scene index from original acquisition evidence
% Validate every entry before replacing the descriptor metadata index.
projectRoot = ecu.project.root();
folder = fullfile(ecu.io.dataRoot(),"S4","F1","dataset");
manifest = readtable(fullfile(folder,"recordings.csv"), ...
    Delimiter=",",ReadVariableNames=true,TextType="string");
outputFile = fullfile(folder,"instances","recording_scene_metadata.json");
entries = cell(height(manifest),1);
selections = cell(height(manifest),1);

for row = 1:height(manifest)
    % Resolve acquisition evidence using the configured scientific-data root.
    manifestPath = ecu.s4.support.dataPath(manifest.SourceRunManifest(row));
    acquisitionFolder = fileparts(manifestPath);
    requestedPath = fullfile(acquisitionFolder,"requested_instance.json");
    appliedPath = fullfile(acquisitionFolder,"applied_configuration.json");
    requested = jsondecode(fileread(requestedPath));
    applied = jsondecode(fileread(appliedPath));
    instance = requested.instance;
    mode = string(requested.acquisition_start);

    assert(instance.instance_id == manifest.Instance(row) && ...
        string(requested.split) == manifest.Split(row), ...
        'ecu:s4:SceneIdentity','Acquisition does not match the dataset manifest.');

    entries{row} = struct( ...
        'Recording',string(manifest.Recording(row)), ...
        'Family',1,'Instance',manifest.Instance(row), ...
        'Split',string(manifest.Split(row)),'SourceMode',mode, ...
        'LeadAcceleration_mps2',instance.obstacles(1).acceleration_mps2, ...
        'BrakingStart_s',applied.plan.lead.braking_start_s, ...
        'BrakingEnd_s',applied.plan.lead.braking_start_s + applied.plan.lead.braking_duration_s, ...
        'InitialLeadSpeed_mps',instance.obstacles(1).initial_speed_mps, ...
        'TargetSpeed_mps',applied.plan.target.speed_kmh / 3.6, ...
        'RunManifestFile',ecu.s4.support.dataPath(manifestPath,Relative=true), ...
        'RequestedInstanceFile',ecu.s4.support.dataPath(requestedPath,Relative=true), ...
        'AppliedConfigurationFile',ecu.s4.support.dataPath(appliedPath,Relative=true), ...
        'ReadbackCount',numel(applied.readbacks), ...
        'MetadataIdentityVerified',true, ...
        'NativeValidationStatus',"pending_native_channel_validation");
    selections{row} = struct('Recording',manifest.Recording(row), ...
        'Instance',manifest.Instance(row),'SourceMode',mode);
end
index = struct('Purpose', ...
    "Verified commanded scene metadata for the declared S4 cohort; not measured acceleration.", ...
    'Recordings',vertcat(entries{:}));
temporaryFile = string(tempname(fileparts(outputFile))) + ".json";
cleanup = onCleanup(@() removeTemporary(temporaryFile));
fid = fopen(temporaryFile,'w','n','UTF-8');

assert(fid >= 0,'ecu:s4:SceneOutput','Cannot create temporary metadata index.');

try
    fprintf(fid,'%s\n',jsonencode(index,PrettyPrint=true));
catch exception
    fclose(fid);
    rethrow(exception)
end
fclose(fid);
for row = 1:height(manifest)
    ecu.s4.preparation.readSceneMetadata(selections{row},temporaryFile,projectRoot);
end
[success,message] = movefile(temporaryFile,outputFile,'f');

assert(success,'ecu:s4:SceneOutput','Cannot publish scene metadata: %s',message);
fprintf('Validated scene metadata for %d recordings: %s\n',height(manifest),outputFile);

function removeTemporary(file)
if isfile(file)
    delete(file);
end
end
