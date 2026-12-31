function artifact = prepareDataset(manifest, options)
%PREPAREDATASET Import future readable recordings and explicit sample identities.
arguments
    manifest table
    options.OutputFolder (1,1) string = ""
end
manifest = ecu.s4.preparation.validateManifest(manifest);
selections = cell(height(manifest), 1);
issues = strings(height(manifest), 1);
sampleCounts = nan(height(manifest), 1);
coverage = repmat("blocked",height(manifest),1);
missingLabelK = strings(height(manifest),1);
for row = 1:height(manifest)
    ecu.s3b.support.reportProgress("S4 preparation", row-1, height(manifest));
    try
        if ismember('SourcePreparationStatus',manifest.Properties.VariableNames) && ...
                string(manifest.SourcePreparationStatus(row)) ~= "readable_prepared"
            error( ...
                'ecu:s4:SourcePreparation', ...
                'Source preparation failed: %s', ...
                string(manifest.SourcePreparationReason(row)));
        end
        saved = load(manifest.ReadableFile(row), 'record');
        config = ecu.s3b.offline_tools.loadStudyConfig(manifest.ConfigFile(row));
        data = ecu.offline_analysis.import_data(saved.record, config);
        ecu.offline_analysis.require_recorded_initialization(data);
        nativeEvidence = ismember('EvidenceMode',manifest.Properties.VariableNames) && ...
            string(manifest.EvidenceMode(row)) == "readable_direct";
        if strlength(manifest.SampleMapFile(row)) > 0
            map = readtable(manifest.SampleMapFile(row), TextType="string");
        else
            assert(nativeEvidence, 'ecu:s4:SampleMap', 'Supply a verified sample map.');

            map = ecu.s4.preparation.directSampleMap(saved.record,data.Records);
        end

        assert(all(ismember({'k','RecordIndex'}, map.Properties.VariableNames)) && ...
            numel(unique(map.k)) == height(map) && numel(unique(map.RecordIndex)) == height(map), ...
            'ecu:s4:SampleMap', 'Require verified one-to-one controller k to native RecordIndex.');

        keep = ecu.s4.preparation.selectSamples(map.k);
        ids = map.RecordIndex(keep);
        [found, positions] = ismember(ids, [data.Records.Index]);

        assert(all(found), 'ecu:s4:MissingSample', 'A declared sample is absent from readable data.');

        selection = struct();
        if strlength(manifest.FrozenEvidenceFile(row)) > 0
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
        else
            assert(nativeEvidence && saved.record.verification.AllOriginalSamplesVerified && ...
                isfield(saved.record.horizon,'OutputSource') && ...
                saved.record.horizon.OutputSource == "direct_sfunction", ...
                'ecu:s4:FrozenProvenance', 'Full direct readable evidence is required when no supplement is supplied.');
        end
        selection.Records = data.Records(positions);
        selection.AllRecords = data.Records;
        if nativeEvidence
            activeRun = unique(map.ResultRunId);
            actualHistory = saved.record.solverOutputs.resultValid(:) == 1 & ...
                saved.record.solverOutputs.resultRunId(:) == activeRun;
            selection.AllRecords = data.Records(actualHistory);
        end
        selection.SampleMap = map(keep,:);
        selection.MissingLabelSamples = setdiff((1:8:153).',selection.SampleMap.k);

        assert(~isempty(selection.Records), 'ecu:s4:MissingSample', 'No required S4 label jobs were recorded.');

        instance = ecu.s4.preparation.readInstanceDefinition( ...
            manifest.InstanceFile(row), manifest.Instance(row));

        assert(instance.family_id == 1 && ...
            instance.instance_id == manifest.Instance(row), ...
            'ecu:s4:ScenarioIdentity', 'Saved instance definition disagrees with the manifest.');

        selection.Config = config;
        selection.Preparation = saved.record.preparation;
        % Save the data-root-relative location and exact readable-content identity.
        selection.SourceFile = ecu.s4.support.dataPath(manifest.ReadableFile(row), Relative=true);
        selection.SourceHash = string(ecu.io.fileSha256(manifest.ReadableFile(row)));
        selection.Recording = manifest.Recording(row);
        selection.Instance = manifest.Instance(row);
        selection.Split = manifest.Split(row);
        selection.ManifestRow = manifest(row,:);
        selections{row} = selection;
        sampleCounts(row) = height(selection.SampleMap);
        missingLabelK(row) = string(mat2str(selection.MissingLabelSamples.'));
        coverage(row) = "complete";
        if ~isempty(selection.MissingLabelSamples)
            coverage(row) = "partial";
        end
    catch exception
        issues(row) = string(exception.identifier) + ": " + string(exception.message);
    end
end
% Persist portable file references in both the manifest and per-recording selections.
fileColumns = ["ReadableFile","ConfigFile","InstanceFile","FrozenEvidenceFile", ...
    "SampleMapFile","DescriptorFile","RunEvidenceFile","SourceRunManifest"];
for column = fileColumns
    if ismember(column, string(manifest.Properties.VariableNames))
        for row = 1:height(manifest)
            manifest.(column)(row) = ecu.s4.support.dataPath(manifest.(column)(row), Relative=true);
        end
    end
end
for row = 1:numel(selections)
    if ~isempty(selections{row})
        selections{row}.ManifestRow = manifest(row,:);
    end
end
artifact = struct( ...
    'Manifest', ...
    manifest, ...
    'Selections', ...
    {selections}, ...
    'Issues', ...
    issues, ...
    'Readiness', ...
    table( ...
        manifest.Recording, ...
        sampleCounts, ...
        coverage, ...
        missingLabelK, ...
        issues, ...
        VariableNames={'Recording','SelectedLabelSamples','Coverage','MissingLabelK','Issue'}));
ecu.s4.support.saveArtifact(options.OutputFolder, "prepared_dataset", artifact);
ecu.s3b.support.reportProgress("S4 preparation", height(manifest), height(manifest));
end
