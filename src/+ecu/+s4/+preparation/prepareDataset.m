function artifact = prepareDataset(manifest, options)
%PREPAREDATASET Import future readable recordings and explicit sample identities.
arguments
    manifest table
    options.OutputFolder (1,1) string = ""
end
manifest = ecu.s4.preparation.validateManifest(manifest);
selections = cell(height(manifest), 1);
issues = strings(height(manifest), 1);
for row = 1:height(manifest)
    ecu.s3b.support.reportProgress("S4 preparation", row-1, height(manifest));
    try
        saved = load(manifest.ReadableFile(row), 'record');
        config = ecu.s3b.offline_tools.loadStudyConfig(manifest.ConfigFile(row));
        data = ecu.offline_analysis.import_data(saved.record, config);
        ecu.offline_analysis.require_recorded_initialization(data);
        map = readtable(manifest.SampleMapFile(row), TextType="string");

        assert(all(ismember({'k','RecordIndex'}, map.Properties.VariableNames)) && ...
            numel(unique(map.k)) == height(map) && numel(unique(map.RecordIndex)) == height(map), ...
            'ecu:s4:SampleMap', 'Require verified one-to-one controller k to native RecordIndex.');

        keep = ecu.s4.preparation.selectSamples(map.k);
        ids = map.RecordIndex(keep);
        [found, positions] = ismember(ids, [data.Records.Index]);

        assert(all(found), 'ecu:s4:MissingSample', 'A declared sample is absent from readable data.');

        selection = struct();
        evidence = load(manifest.FrozenEvidenceFile(row), 'frozenEvidence', 'provenance');

        assert(string(evidence.provenance.Recording) == manifest.Recording(row) && ...
            string(evidence.provenance.BuildIdentity) == manifest.BuildIdentity(row), ...
            'ecu:s4:FrozenProvenance', 'Frozen evidence belongs to a different recording/build.');

        fields = fieldnames(evidence.frozenEvidence);
        [evidenceFound,evidenceOrder] = ismember([data.Records.Index], [evidence.frozenEvidence.Index]);

        assert(all(evidenceFound), 'ecu:s4:FrozenCoverage', 'Full history needs indexed genuine frozen evidence.');

        for recordIndex = 1:numel(data.Records)
            extra = evidence.frozenEvidence(evidenceOrder(recordIndex));

            assert(extra.Time_s == data.Records(recordIndex).Time_s, ...
                'ecu:s4:FrozenTime', 'Frozen-evidence native timestamp mismatch.');

            for fieldIndex = 1:numel(fields)
                field = fields{fieldIndex};
                if isfield(data.Records,field) && ~isempty(data.Records(recordIndex).(field))
                    assert(isequaln(data.Records(recordIndex).(field),extra.(field)), ...
                        'ecu:s4:FrozenConflict', 'Conflicting canonical field %s.', field);
                end
                data.Records(recordIndex).(field) = extra.(field);
            end
        end
        selection.Records = data.Records(positions);
        selection.AllRecords = data.Records;
        selection.SampleMap = map(keep,:);
        instanceData = load(manifest.InstanceFile(row), 'instance');

        assert(instanceData.instance.family_id == 1 && ...
            instanceData.instance.instance_id == manifest.Instance(row), ...
            'ecu:s4:ScenarioIdentity', 'Saved instance definition disagrees with the manifest.');

        selection.Config = config;
        selection.Preparation = saved.record.preparation;
        selection.SourceFile = manifest.ReadableFile(row);
        selection.Recording = manifest.Recording(row);
        selection.Instance = manifest.Instance(row);
        selection.Split = manifest.Split(row);
        selection.ManifestRow = manifest(row,:);
        selections{row} = selection;
    catch exception
        issues(row) = string(exception.identifier) + ": " + string(exception.message);
    end
end
artifact = struct( ...
    'Manifest', ...
    manifest, ...
    'Selections', ...
    {selections}, ...
    'Issues', ...
    issues);
ecu.s4.support.saveArtifact(options.OutputFolder, "prepared_dataset", artifact);
ecu.s3b.support.reportProgress("S4 preparation", height(manifest), height(manifest));
end
