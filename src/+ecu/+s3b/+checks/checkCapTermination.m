function result = checkCapTermination(evidence, options)
    %CHECKCAPTERMINATION Check commanded cap counts and status codes, retaining every trial.
    arguments
        evidence (1,1) struct = struct()
        options.OutputFolder (1,1) string = ""
    end

    result = ecu.s3b.support.newResult("01", evidence, "Trials");
    if result.Status == "blocked"
        result = ecu.s3b.support.publish(result, options.OutputFolder);
        return
    end


    t = evidence.Trials;
    assert(istable(t) && all(ismember({'RecordId','Cap','Iterations','Status','NeedsMore'}, ...
        t.Properties.VariableNames)), 'ecu:s3b:Trials', 'Invalid termination trial table.');

    hard = t.NeedsMore;
    selected = hard & ismember(t.Cap, [1 3 10]);
    ids = unique(string(t.RecordId(hard)));
    complete = numel(ids) >= 10 && any(~hard & t.Status == 0);
    for k = 1:numel(ids)
        complete = complete && all(ismember([1 3 10], t.Cap(string(t.RecordId) == ids(k) & hard)));
    end
    passed = all(t.Iterations(selected) == t.Cap(selected) & t.Status(selected) == 2);
    result.Measurements = struct('Trials', t, 'HardRecords', numel(ids));
    result = ecu.s3b.support.verdict(result, passed, complete, ...
        'Require ten hard records at caps 1/3/10 and a converged control record.');

    result = ecu.s3b.support.publish(result, options.OutputFolder);
end
