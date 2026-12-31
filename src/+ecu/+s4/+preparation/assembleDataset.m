function artifact = assembleDataset(prepared, studyRoot, options)
%ASSEMBLEDATASET Validate and join saved label trials and descriptor artifacts.
arguments
    prepared (1,1) struct
    studyRoot (1,1) string
    options.ReferenceProfile (1,1) string = "reference_mirror"
    options.OutputFolder (1,1) string = ""
    options.TableOutputFolder (1,1) string = fullfile( ...
        ecu.io.dataRoot(),"S4","F1","analysis","full_dataset","run_write_tables")
    options.TimingEvidenceFile (1,1) string = ""
    options.SignalMap (1,1) struct = ecu.s3b.offline_tools.descriptorSignalMap()
    options.DescriptorRoot (1,1) string = fullfile(ecu.io.dataRoot(),"S4","F1","descriptors")
    options.SceneMetadataFile (1,1) string = fullfile( ...
        ecu.io.dataRoot(),"S4","F1","dataset","instances","recording_scene_metadata.json")
end
assert(isfield(prepared,'PreparedHash'), 'ecu:s4:AssemblyPreparation', ...
    'Load prepared_dataset.mat using ecu.s4.support.readArtifact.');
labels = cell(0,1);
descriptors = cell(numel(prepared.Selections),1);
outcomes = cell(numel(prepared.Selections),1);
traces = cell(numel(prepared.Selections),1);
columnSets = struct();
recordingStatus = repmat("pending",height(prepared.Manifest),1);
recordingReason = strings(height(prepared.Manifest),1);
outcomeStatus = repmat("unavailable",height(prepared.Manifest),1);
for runIndex = 1:numel(prepared.Selections)
    selection = prepared.Selections{runIndex};
    if isempty(selection) || strlength(string(prepared.Issues(runIndex))) > 0
        recordingStatus(runIndex) = "blocked_preparation";
        recordingReason(runIndex) = string(prepared.Issues(runIndex));
        continue
    end
    % Validate saved descriptors against current prepared data, metadata and code.
    identity = ecu.s4.preparation.descriptorIdentity( ...
        selection, prepared.PreparedHash, options.SignalMap, options.SceneMetadataFile);
    descriptor = ecu.s4.preparation.readDescriptors( ...
        fullfile(options.DescriptorRoot,selection.Recording,'descriptors.mat'), identity);
    expectedK = selection.SampleMap.k;
    assert(height(descriptor.Table) == numel(expectedK) && ...
        isequal(descriptor.Table.k(:),expectedK(:)), ...
        'ecu:s4:DescriptorSamples', 'Saved descriptor jobs differ from the prepared selection.');
    descriptors{runIndex} = descriptor.Table;
    if isempty(fieldnames(columnSets))
        columnSets = descriptor.ColumnSets;
    end

    assert(isequaln(columnSets,descriptor.ColumnSets), 'ecu:s4:Columns', 'Descriptor registry changed between runs.');

    for sampleIndex = 1:numel(selection.Records)
        k = selection.SampleMap.k(sampleIndex);
        file = fullfile( ...
            studyRoot, ...
            selection.Recording, ...
            options.ReferenceProfile, ...
            "sample_"+compose('%06d',k), ...
            'trial.mat');
        saved = load(file,'artifact');
        trial = saved.artifact;

        assert(isequaln(trial.Record,selection.Records(sampleIndex)) && ...
            isequaln(trial.Config,selection.Config) && trial.Profile == options.ReferenceProfile && ...
            string(trial.Recording) == string(selection.Recording) && ...
            trial.Instance == selection.Instance && trial.k == k && ...
            string(trial.BuildIdentity) == string(selection.ManifestRow.BuildIdentity), ...
            'ecu:s4:TrialIdentity', 'Saved trial has different frozen inputs or reference profile.');

        pair = trial.Labels;
        pair.k(:) = k;
        pair.family = repmat("F1",height(pair),1);
        pair.instance = repmat(selection.Instance,height(pair),1);
        pair.recording = repmat(selection.Recording,height(pair),1);
        pair.split = repmat(selection.Split,height(pair),1);
        for row = 1:height(pair)
            history = trial.Histories.(string(pair.start(row)));
            for prefix = ["eps","rdiag","obs"]
                source = prefix;
                if prefix == "eps"
                    source = "epsilon";
                end
                for iteration = 0:60
                    column = prefix+"_"+string(iteration);
                    if ~ismember(column,string(pair.Properties.VariableNames))
                        pair.(column) = nan(height(pair),1);
                    end
                    position = find(history.sqp_iter == iteration);
                    if isscalar(position)
                        pair.(column)(row) = history.(source)(position);
                    end
                end
            end
        end
        labels{end+1,1} = pair; %#ok<AGROW>
    end
    recordingStatus(runIndex) = "assembled";
    evidenceFile = string(selection.ManifestRow.RunEvidenceFile);
    if ismissing(evidenceFile) || strlength(evidenceFile) == 0 || ~isfile(evidenceFile)
        continue
    end
    evidence = load(evidenceFile,'outcome','trace');

    assert(istable(evidence.outcome) && height(evidence.outcome) == 1 && ...
        all(ismember({'Recording','Completed','Collision','Stopped','RunOff','SoftwareFailure', ...
        'EventTime_s','PostFailureFraction','ObservedDuration_s','Jcl'}, evidence.outcome.Properties.VariableNames)), ...
        'ecu:s4:RunEvidence', 'Supply measured A9.11 run outcomes; never infer completion from a MAT file.');
    assert(string(evidence.outcome.Recording) == selection.Recording, ...
        'ecu:s4:OutcomeRecording', 'Run evidence belongs to a different recording.');

    outcomes{runIndex} = evidence.outcome;
    traces{runIndex} = evidence.trace;
    outcomeStatus(runIndex) = "available";
end
assert(~isempty(labels),'ecu:s4:AssemblyEmpty','No prepared trial labels were assembled.');
descriptors = descriptors(~cellfun(@isempty,descriptors));
outcomes = outcomes(~cellfun(@isempty,outcomes));
runOutcomes = table();
if ~isempty(outcomes)
    runOutcomes = vertcat(outcomes{:});
end
assemblyReport = table(prepared.Manifest.Recording,prepared.Manifest.Split, ...
    recordingStatus,recordingReason,outcomeStatus, ...
    VariableNames={'Recording','Split','Status','Reason','OutcomeStatus'});
artifact = struct( ...
    'Labels', ...
    vertcat(labels{:}), ...
    'Descriptors', ...
    vertcat(descriptors{:}), ...
    'ColumnSets', ...
    columnSets, ...
    'Manifest', ...
    prepared.Manifest, ...
    'RunOutcomes', ...
    runOutcomes, ...
    'Traces', ...
    {traces}, ...
    'Timing', ...
    struct( ...
        'Status', ...
        "unverified", ...
        'Reason', ...
        "Load same-machine/session A9.12 calibration separately."), ...
    'ReferenceProfile', ...
    options.ReferenceProfile);
artifact.AssemblyReport = assemblyReport;
artifact.TableOutputFolder = options.TableOutputFolder;
featureNames = string(columnSets.DS2);
featureMissing = zeros(numel(featureNames),1);
for featureIndex = 1:numel(featureNames)
    featureMissing(featureIndex) = nnz(~isfinite(artifact.Descriptors.(featureNames(featureIndex))));
end
artifact.FeatureAvailability = table(featureNames(:),featureMissing, ...
    VariableNames={'Feature','MissingLaunches'});
%% readiness dataset
artifact.Readiness = ecu.s4.preparation.datasetReadiness(artifact);
if strlength(options.TimingEvidenceFile) > 0
    artifact.Timing = ecu.s4.support.readArtifact(options.TimingEvidenceFile);
end
% The MAT keeps full tables; canonical A8 CSVs are written once below.
ecu.s4.support.saveArtifact(options.OutputFolder,"dataset_v1",artifact,ExportTables=false);
ecu.s4.preparation.writeDatacard(artifact,options.OutputFolder);
if strlength(options.OutputFolder) > 0
    writetable(assemblyReport,fullfile(options.OutputFolder,'assembly_coverage.csv'));
    writetable(artifact.FeatureAvailability,fullfile(options.OutputFolder,'descriptor_availability.csv'));
    ecu.s4.support.saveArtifact(options.OutputFolder,'dataset_readiness',artifact.Readiness);
    writetable(artifact.Readiness.HT,fullfile(options.OutputFolder,'dataset_readiness_HT.csv'));
    writetable(artifact.Readiness.HF,fullfile(options.OutputFolder,'dataset_readiness_HF.csv'));
    ecu.s3b.reporting.writeTables( ...
        artifact.Labels, ...
        artifact.Descriptors, ...
        artifact.ColumnSets, ...
        OutputFolder=options.TableOutputFolder);
    identity = artifact.Labels(:,{'instance','recording','k','start'});
    identity.A8Row = (1:height(identity)).';
    if strlength(options.TableOutputFolder) > 0
        writetable(identity,fullfile(options.TableOutputFolder,"labels_row_identity.csv"));
    end
end
end
