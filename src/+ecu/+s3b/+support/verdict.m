function result = verdict(result, passed, complete, reason)
    %VERDICT Separate measured failure, full pass and incomplete coverage.
    assert(isscalar(passed) && isscalar(complete), 'ecu:s3b:Verdict', ...
        'Pass and completeness flags must be scalar.');

    result.Status = "unverified";
    if ~passed
        result.Status = "failed";
    elseif complete
        result.Status = "passed";
    end
    result.Reason = string(reason);
end
