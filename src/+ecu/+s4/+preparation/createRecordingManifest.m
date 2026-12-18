function manifest = createRecordingManifest(summaryFile, options)
%CREATERECORDINGMANIFEST Index the complete acquisition cohort without new solves.
% Uses existing readable files, the saved instance library and declared build
% metadata. Failed recordings remain explicit rows; no source is silently excluded.
arguments
    summaryFile (1,1) string
    options.ConfigFile (1,1) string
    options.InstanceLibrary (1,1) string
    options.MetadataFolder (1,1) string
    options.ConfigMatchConfirmed (1,1) logical = false
    options.OutputFolder (1,1) string = ""
end

assert(options.ConfigMatchConfirmed, 'ecu:s4:ConfigConfirmation', ...
    'Confirm the archived config matches the recorded controller before creating the manifest.');

config = ecu.s3b.offline_tools.loadStudyConfig(options.ConfigFile);
library = ecu.s4.support.readArtifact(options.InstanceLibrary);
summary = readtable(summaryFile, TextType="string");
required = {'Recording','Instance','Split','ReadableFile','Status','Reason'};

assert(all(ismember(required,summary.Properties.VariableNames)) && height(summary) > 0, ...
    'ecu:s4:PreparationSummary', 'Expected the complete readable preparation summary.');
assert(config.nx == 5 && config.N == 40 && ...
    all(ismember(summary.Instance,library.Cohort.Instance)), ...
    'ecu:s4:InstanceLibrary', 'A recording is absent from the existing instance library.');

count = height(summary);
manifest = table();
manifest.Instance = summary.Instance;
manifest.Split = string(summary.Split);
manifest.Recording = string(summary.Recording);
manifest.ReadableFile = string(summary.ReadableFile);
manifest.ReadableFile(ismissing(manifest.ReadableFile)) = "";
manifest.ConfigFile = repmat(options.ConfigFile,count,1);
manifest.InstanceFile = repmat(options.InstanceLibrary,count,1);
manifest.FrozenEvidenceFile = repmat("",count,1);
manifest.SampleMapFile = repmat("",count,1);
manifest.DescriptorFile = repmat("",count,1);
manifest.RunEvidenceFile = repmat("",count,1);
manifest.BuildIdentity = strings(count,1);
manifest.EvidenceMode = repmat("readable_direct",count,1);
manifest.SourcePreparationStatus = string(summary.Status);
manifest.SourcePreparationReason = string(summary.Reason);
manifest.SourceRunManifest = strings(count,1);
manifest.AcquisitionPhase = strings(count,1);
manifest.ConfigMatchConfirmed = true(count,1);
pattern = '^(?<Prefix>F1_\d{4}_(?:warm|cold)_run\d+)_(?:training|calibration)_attempt(?<Attempt>\d+)$';
for row = 1:count
    identity = regexp( ...
        char(manifest.Recording(row)), ...
        pattern, ...
        'names', ...
        'once');

    assert( ...
        ~isempty(identity), ...
        'ecu:s4:RecordingName', ...
        'Cannot associate acquisition metadata with %s.', ...
        manifest.Recording(row));

    folder = fullfile( ...
        options.MetadataFolder, ...
        'recordings', ...
        identity.Prefix, ...
        compose('attempt_%02d',str2double(identity.Attempt)));
    runFile = fullfile(folder,'run_manifest.json');
    request = jsondecode(fileread(fullfile(folder,'requested_instance.json')));
    acquisition = jsondecode(fileread(runFile));
    profile = jsondecode(fileread(fullfile(folder,'machine_profile.json')));

    assert(request.instance.instance_id == manifest.Instance(row) && ...
        request.instance.family_id == 1 && string(request.split) == manifest.Split(row), ...
        'ecu:s4:RecordingIdentity', 'Requested instance and recording summary disagree.');

    libraryRow = library.Cohort.Instance == manifest.Instance(row);

    assert(nnz(libraryRow) == 1, 'ecu:s4:InstanceLibrary', 'Instance library identity is duplicated.');
    expectedInstance = jsondecode(jsonencode(library.Instances{libraryRow}));

    assert(isequaln(expectedInstance,request.instance), ...
        'ecu:s4:ScenarioIdentity', 'Acquisition requested values differ from the saved instance library.');
    assert(isfield(profile,'application_identity_confirmed') && ...
        isequal(profile.application_identity_confirmed,true) && ...
        string(profile.application_build_identity) == string(acquisition.application_build_identity), ...
        'ecu:s4:BuildIdentity', 'Acquisition/profile application identity is not confirmed.');

    manifest.BuildIdentity(row) = string(acquisition.application_build_identity);
    manifest.SourceRunManifest(row) = runFile;
    manifest.AcquisitionPhase(row) = string(acquisition.phase);
end
manifest = ecu.s4.preparation.validateManifest(manifest);
if strlength(options.OutputFolder) > 0
    ecu.s4.support.ensureReadmeMap(options.OutputFolder);
    configArchive = fullfile(options.OutputFolder,'recorded_solver_config.mat');
    if isfile(configArchive)
        archivedConfig = ecu.s3b.offline_tools.loadStudyConfig(configArchive);

        assert(isequaln(config,archivedConfig), ...
            'ecu:s4:ConfigArchive', 'Existing recording configuration differs; preserve it and resolve the cohort.');
    else
        save(configArchive,'config');
    end
    manifest.ConfigFile(:) = configArchive;
    writetable(manifest,fullfile(options.OutputFolder,'recordings.csv'));
end
end
