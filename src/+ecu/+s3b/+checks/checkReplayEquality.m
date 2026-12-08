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
    for k = 1:numel(pairs)
        p = pairs(k);
        comparison = ecu.offline_analysis.compare_iterates(p.Logged, p.Replayed);
        equal(k) = comparison.Equal && p.LoggedCap == p.ReplayedCap;
        completeInputs(k) = p.RecordedInitializationComplete;
    end
    complete = ecu.s3b.support.cohortComplete(evidence, 5) && numel(pairs) == height(evidence.Metadata);
    result.Measurements = struct( ...
        'Equal', ...
        equal, ...
        'InitializationComplete', ...
        completeInputs);
    if ~all(completeInputs)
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
