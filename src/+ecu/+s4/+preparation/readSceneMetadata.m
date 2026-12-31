function metadata = readSceneMetadata(selection, file, metadataRoot)
%READSCENEMETADATA Read verified commanded scene settings for this acquisition.
% Recheck source identities/readbacks; metadata never supplies measured speeds.
arguments
    selection (1,1) struct
    file (1,1) string = ""
    metadataRoot (1,1) string = ecu.project.root()
end
metadata = struct( ...
    'Available', ...
    false, ...
    'Reason', ...
    "No verified scene metadata supplied.");
if strlength(file) == 0
    return
end

assert(isfile(file), 'ecu:s4:SceneMetadata', 'Scene metadata index is missing: %s', file);

%% reads the json file for each instance metadata (used to create scene) 
% while performing simulation: so it's modeldesk scene and road config
index = jsondecode(fileread(file)); % json file is created using run_prepare_scene_metadata.m 
entries = index.Recordings; % it is multiple instances metadata
row = find(string({entries.Recording}) == string(selection.Recording));
if isempty(row)
    metadata.Reason = "No metadata index entry matches this recording.";
    return
end

assert(isscalar(row), 'ecu:s4:SceneMetadata', 'Duplicate scene metadata recording identity.');

entry = entries(row);
root = metadataRoot;
manifestFile = evidencePath(string(entry.RunManifestFile),root);
requestedFile = evidencePath(string(entry.RequestedInstanceFile),root);
appliedFile = evidencePath(string(entry.AppliedConfigurationFile),root);
manifest = jsondecode(fileread(manifestFile));
requested = jsondecode(fileread(requestedFile));
applied = jsondecode(fileread(appliedFile));
instance = requested.instance;

% all the instances metadata need to match with the recording data for
% reliability of the work
assert(manifest.capture_complete && string(manifest.output_stem) == string(selection.Recording) && ...
    instance.family_id == 1 && instance.instance_id == entry.Instance && ...
    instance.instance_id == selection.Instance && ...
    string(requested.recording) == string(manifest.recording) && ...
    string(applied.plan.recording) == string(manifest.recording) && ...
    applied.plan.instance == entry.Instance && string(requested.split) == string(entry.Split), ...
    'ecu:s4:SceneMetadata', 'Acquisition/instance metadata does not match this recording.');
if isfield(selection,'SourceMode')

    assert(string(requested.acquisition_start) == string(selection.SourceMode), ...
        'ecu:s4:SceneMetadata', 'Acquisition mode differs from the metadata.');
end
acceleration = instance.obstacles(1).acceleration_mps2;
start = applied.plan.lead.braking_start_s;
finish = start+applied.plan.lead.braking_duration_s;

assert(isfinite(acceleration) && acceleration < 0 && isfinite(start) && ...
    isfinite(finish) && finish > start && ...
    abs(acceleration-entry.LeadAcceleration_mps2) <= 1e-10 && ...
    abs(acceleration+applied.plan.lead.deceleration_mps2) <= 1e-10 && ...
    abs(start-entry.BrakingStart_s) <= 1e-10 && abs(finish-entry.BrakingEnd_s) <= 1e-10, ...
    'ecu:s4:SceneMetadata', 'Commanded acceleration/braking phase differs from the verified index.');

initialSpeed = instance.obstacles(1).initial_speed_mps;

assert(isfinite(initialSpeed) && initialSpeed > 0 && ...
    abs(initialSpeed-entry.InitialLeadSpeed_mps) <= 1e-10 && ...
    abs(initialSpeed-applied.plan.lead.speed_kmh/3.6) <= 1e-10, ...
    'ecu:s4:SceneMetadata', 'Initial lead speed differs from the verified braking-profile definition.');

for readback = reshape(applied.readbacks,1,[])
    expected = readback.requested;
    actual = readback.actual;
    if isnumeric(expected) && isnumeric(actual)
        agrees = isequal(size(expected),size(actual)) && ...
            all(abs(expected-actual) <= 1e-10*max(1,abs(expected)),'all');
    else
        agrees = isequaln(expected,actual);
    end

    assert(agrees, 'ecu:s4:SceneMetadata', 'Applied ModelDesk readback differs from its request.');
end
metadata = entry;
metadata.Available = true;
metadata.Reason = "";
metadata.SourceFile = file;
metadata.Source = "verified acquisition/ModelDesk commanded acceleration; not measured acceleration";
metadata.SourceFiles = [string(file);string(manifestFile);string(requestedFile);string(appliedFile)];
end

function path = evidencePath(file, root)
% Resolve current data-root references and older checkout-relative S4 references.
normalized = replace(file,"\","/");
if startsWith(normalized,"S4/") || startsWith(normalized,"data/S4/") || ...
        contains(normalized,"/data/S4/")
    path = ecu.s4.support.dataPath(file);
else
    path = fullfile(root,file);
end
end
