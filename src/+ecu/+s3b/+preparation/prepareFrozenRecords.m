function result = prepareFrozenRecords(readable, config, preparation)
    %PREPAREFROZENRECORDS Reuse the canonical importer after timing verification; never reconstruct missing initialization.
    result = ecu.s3b.support.newResult("frozen_records", struct(), strings(0,1));
    if preparation.Status ~= "prepared"
        result.Status = "blocked";
        result.Reason = "Prepare maneuver boundaries before importing frozen records.";
        return
    end
    data = ecu.offline_analysis.import_data(readable, config);
    ecu.offline_analysis.require_recorded_initialization(data);
    keep = false(size(data.Records));
    for k = 1:numel(data.Records)
        keep(k) = ecu.s3b.support.requirePrepared(preparation, data.Records(k));
    end
    result.Measurements = struct('Source', data.Source, 'Config', data.Config, ...
        'Records', data.Records(keep), 'OriginalRecordIndices', [data.Records(keep).Index]);
    result.Status = "inspected";
    result.Reason = "Existing canonical importer retained native times and source indices; no solve or export.";
end
