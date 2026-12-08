function result = selectSamples(metadata, perFamily, seed)
    %SELECTSAMPLES Select a reproducible family-stratified cohort without changing global RNG state.
    assert(istable(metadata) && all(ismember({'RecordId','Family'}, ...
        metadata.Properties.VariableNames)), 'ecu:s3b:Metadata', 'Need RecordId and Family.');
    assert(numel(unique(string(metadata.RecordId))) == height(metadata), ...
        'ecu:s3b:DuplicateRecords', 'Record IDs must be unique before selection.');

    stream = RandStream('mt19937ar', 'Seed', seed);
    rows = zeros(0, 1);
    for family = ["F1","F2","F3","F4"]
        available = find(string(metadata.Family) == family);

        assert(numel(available) >= perFamily, 'ecu:s3b:CohortSize', ...
            'Insufficient records in %s.', family);

        pick = randperm(stream, numel(available), perFamily);
        rows = [rows; available(pick(:))]; %#ok<AGROW>
    end
    result = struct('Metadata', metadata(rows, :), 'Seed', seed);
end
