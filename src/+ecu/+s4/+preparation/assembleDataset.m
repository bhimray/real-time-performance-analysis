function artifact = assembleDataset(prepared, studyRoot, options)
%ASSEMBLEDATASET Join saved trials and existing descriptor/table writer contracts.
arguments
    prepared (1,1) struct
    studyRoot (1,1) string
    options.ReferenceProfile (1,1) string = "reference_mirror"
    options.OutputFolder (1,1) string = ""
    options.TimingEvidenceFile (1,1) string = ""
    options.SignalMap (1,1) struct = ecu.s3b.offline_tools.descriptorSignalMap()
end
labels = cell(0,1);
descriptors = cell(numel(prepared.Selections),1);
outcomes = cell(numel(prepared.Selections),1);
traces = cell(numel(prepared.Selections),1);
columnSets = struct();
for runIndex = 1:numel(prepared.Selections)
    selection = prepared.Selections{runIndex};
    readable = load(selection.SourceFile,'record');
    descriptor = ecu.s4.preparation.buildDescriptors(selection,readable.record,options.SignalMap);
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
            isequaln(trial.Config,selection.Config) && trial.Profile == options.ReferenceProfile, ...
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
    evidence = load(selection.ManifestRow.RunEvidenceFile,'outcome','trace');

    assert(istable(evidence.outcome) && height(evidence.outcome) == 1 && ...
        all(ismember({'Recording','Completed','Collision','Stopped','RunOff','SoftwareFailure', ...
        'EventTime_s','PostFailureFraction','ObservedDuration_s','Jcl'}, evidence.outcome.Properties.VariableNames)), ...
        'ecu:s4:RunEvidence', 'Supply measured A9.11 run outcomes; never infer completion from a MAT file.');
    assert(string(evidence.outcome.Recording) == selection.Recording, ...
        'ecu:s4:OutcomeRecording', 'Run evidence belongs to a different recording.');

    outcomes{runIndex} = evidence.outcome;
    traces{runIndex} = evidence.trace;
end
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
    vertcat(outcomes{:}), ...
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
if strlength(options.TimingEvidenceFile) > 0
    artifact.Timing = ecu.s4.support.readArtifact(options.TimingEvidenceFile);
end
ecu.s4.support.saveArtifact(options.OutputFolder,"dataset_v1",artifact);
ecu.s4.preparation.writeDatacard(artifact,options.OutputFolder);
if strlength(options.OutputFolder) > 0
    ecu.s3b.reporting.writeTables( ...
        artifact.Labels, ...
        artifact.Descriptors, ...
        artifact.ColumnSets, ...
        OutputFolder=options.OutputFolder);
    identity = artifact.Labels(:,{'instance','recording','k','start'});
    identity.A8Row = (1:height(identity)).';
    writetable(identity,fullfile(options.OutputFolder,"labels_row_identity.csv"));
end
end
