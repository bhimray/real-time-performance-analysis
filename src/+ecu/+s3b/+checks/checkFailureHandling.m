function result = checkFailureHandling(evidence, options)
    %CHECKFAILUREHANDLING Aggregate the nine independent failure tests without implementing another policy.
    arguments
        evidence (1,1) struct = struct()
        options.OutputFolder (1,1) string = ""
    end

    result = ecu.s3b.support.newResult("06", evidence, "Traces");
    if result.Status == "blocked"
        result = ecu.s3b.support.publish(result, options.OutputFolder);
        return
    end


    traces = evidence.Traces;
    if isempty(traces)
        result.Status = "unverified";
        result.Reason = "No failure traces supplied.";
        result = ecu.s3b.support.publish(result, options.OutputFolder);
        return
    end
    ids = string({traces.CaseId});
    complete = numel(traces) == 9 && numel(unique(ids)) == 9;
    passed = ~isempty(traces);
    for k = 1:9
        complete = complete && any(ids == compose('%02d', k));
    end
    for k = 1:numel(traces)
        passed = passed && string(traces(k).Status) ~= "failed";
        complete = complete && string(traces(k).Status) == "passed";
    end
    result.Measurements = struct('Cases', ids, 'Statuses', string({traces.Status}));
    result = ecu.s3b.support.verdict(result, passed, complete, ...
        'Consume all nine real-wrapper trace verdicts; blocked traces cannot certify failure handling.');

    result = ecu.s3b.support.publish(result, options.OutputFolder);
end
