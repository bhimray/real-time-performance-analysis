function result = checkRegularizationNeutrality(evidence, options)
    %CHECKREGULARIZATIONNEUTRALITY Compare iteration counts and first inputs against the isolated NO_REGULARIZE variant.
    arguments
        evidence (1,1) struct = struct()
        options.OutputFolder (1,1) string = ""
    end

    result = ecu.s3b.support.newResult("13", evidence, ["OnlineIterations","NoRegIterations","OnlineInputs","NoRegInputs","OnlineStatus","NoRegStatus"]);
    if result.Status == "blocked"
        result = ecu.s3b.support.publish(result, options.OutputFolder);
        return
    end


    count = numel(evidence.OnlineIterations);

    assert(isequal(size(evidence.OnlineInputs),[count 3]) && ...
        isequal(size(evidence.NoRegInputs),[count 3]) && ...
        numel(evidence.NoRegIterations) == count && numel(evidence.OnlineStatus) == count && ...
        numel(evidence.NoRegStatus) == count, 'ecu:s3b:NoRegEvidence', ...
        'Comparison arrays must contain one aligned row per sample.');

    a = evidence.OnlineInputs ./ [9000 9000 6000];
    b = evidence.NoRegInputs ./ [9000 9000 6000];
    equal = all(isfinite(a) & isfinite(b) & ...
        abs(a-b) <= 1e-6 + 1e-6 * max(abs(a), abs(b)), 2) & ...
        evidence.OnlineIterations(:) == evidence.NoRegIterations(:);
    failed = ~ismember(evidence.OnlineStatus(:), [0 2]) | ...
        ~ismember(evidence.NoRegStatus(:), [0 2]);
    result.Measurements = struct( ...
        'Equal', ...
        equal, ...
        'VariantFailure', ...
        failed, ...
        'Recommendation', ...
        "If unequal, review the requirement to change the online configuration to NO_REGULARIZE before freeze; no automatic model change.");
    complete = numel(equal) >= 20 && isfield(evidence,'VariantIdentity') && ...
        strlength(string(evidence.VariantIdentity)) > 0;
    if isfield(evidence,'RecordIds')

        assert(numel(evidence.RecordIds) == count && numel(unique(string(evidence.RecordIds))) == count, ...
            'ecu:s3b:NoRegIdentity','Use unique recording/original-sample IDs within each start.');

        result.Measurements.RecordIds = evidence.RecordIds;
    end
    if isfield(evidence,'InputErrors')
        complete = complete && isempty(evidence.InputErrors);
        result.Measurements.InputErrors = evidence.InputErrors;
    end
    if isfield(evidence,'OnlineOptionsVerified')

        assert(numel(evidence.OnlineOptionsVerified) == count,'ecu:s3b:NoRegEvidence', ...
            'Option-verification flags must align with compared samples.');

        complete = complete && all(evidence.OnlineOptionsVerified);
        result.Measurements.OnlineOptionsVerified = evidence.OnlineOptionsVerified;
    end
    result.Measurements.OnlineStatus = evidence.OnlineStatus;
    result.Measurements.NoRegStatus = evidence.NoRegStatus;
    result.Measurements.OnlineIterations = evidence.OnlineIterations;
    result.Measurements.NoRegIterations = evidence.NoRegIterations;
    result = ecu.s3b.support.verdict( ...
        result, ...
        all(equal & ~failed) && ~isempty(equal), ...
        complete, ...
        'Existing physical inputs are comparison-scaled; equality constants are both 1e-6.');

    if isfield(evidence,'OnlineOptionsVerified') && any(~evidence.OnlineOptionsVerified)
        result.Reason = result.Reason+" Original solver options absent in older replay data; settings attribution remains unverified.";
    end

    result = ecu.s3b.support.publish(result, options.OutputFolder);
end
