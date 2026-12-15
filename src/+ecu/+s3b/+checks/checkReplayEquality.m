function result = checkReplayEquality(evidence, options)
    %CHECKREPLAYEQUALITY Compare complete logged and replayed iterates using the existing baseline comparator.
    arguments
        evidence (1,1) struct = struct()
        options.OutputFolder (1,1) string = ""
    end

    result = ecu.s3b.support.newResult("03", evidence, "Pairs");
    if result.Status == "blocked"
        result = ecu.s3b.support.publish(result, options.OutputFolder);
        return
    end


    pairs = evidence.Pairs;
    equal = false(numel(pairs), 1);
    completeInputs = false(size(equal));
    capsVerified = true(size(equal));
    differences = NaN(size(equal));
    failedFields = cell(size(equal));
    for k = 1:numel(pairs)
        p = pairs(k);
        comparison = ecu.offline_analysis.compare_iterates(p.Logged, p.Replayed);
        equal(k) = comparison.Equal && p.LoggedCap == p.ReplayedCap;
        completeInputs(k) = p.RecordedInitializationComplete;
        if isfield(p,'CapVerified')
            capsVerified(k) = p.CapVerified;
        end
        differences(k) = comparison.MaxScaledDifference;
        failedFields{k} = comparison.FailedFields;
    end
    complete = ecu.s3b.support.cohortComplete(evidence, 5) && numel(pairs) == height(evidence.Metadata);
    result.Measurements = struct( ...
        'Equal', ...
        equal, ...
        'InitializationComplete', ...
        completeInputs);
    result.Measurements.CapVerified = capsVerified;
    result.Measurements.MaxScaledDifference = differences;
    result.Measurements.FailedFields = failedFields;
    if isfield(evidence,'TestedRecordIds')

        assert(numel(evidence.TestedRecordIds) == numel(pairs) && ...
            numel(unique(evidence.TestedRecordIds)) == numel(pairs), ...
            'ecu:s3b:ReplayIdentity','Replay pairs must have unique original recording/sample identities.');
    end
    if ~all(capsVerified)
        result.Status = "unverified";
        result.Reason = "The saved replay does not verify its actual execution cap; equality remains diagnostic.";
    elseif ~all(completeInputs)
        result.Status = "unverified";
        result.Reason = "Exact replay cannot be established with incomplete incoming initialization.";
    else
        result = ecu.s3b.support.verdict( ...
            result, ...
            all(equal) && ~isempty(equal), ...
            complete, ...
            'Elementwise existing five-state A9.1 comparison at the logged cap.');
    end

    result = ecu.s3b.support.publish(result, options.OutputFolder);
end
