function result = checkLabelReproducibility(evidence, options)
    %CHECKLABELREPRODUCIBILITY Compare two independently generated saved label outputs exactly.
    arguments
        evidence (1,1) struct = struct()
        options.OutputFolder (1,1) string = ""
    end

    result = ecu.s3b.support.newResult("05", evidence, ["First","Second"]);
    if result.Status == "blocked"
        result = ecu.s3b.support.publish(result, options.OutputFolder);
        return
    end


    equal = isequaln(evidence.First, evidence.Second);
    complete = ecu.s3b.support.cohortComplete(evidence, 5) && ...
        istable(evidence.First) && istable(evidence.Second);
    if complete
        t = evidence.First;
        complete = height(t) == 2*height(evidence.Metadata) && all(ismember({'RecordId','start','ref_status'}, ...
            t.Properties.VariableNames));
        if complete
            for k = 1:height(evidence.Metadata)
                rows = string(t.RecordId) == string(evidence.Metadata.RecordId(k));
                complete = complete && nnz(rows) == 2 && ...
                    all(ismember(["warm","cold"], string(t.start(rows))));
            end
        end
    end
    result.Measurements = struct('Identical', equal);
    result = ecu.s3b.support.verdict( ...
        result, ...
        equal, ...
        complete, ...
        'Values, statuses and missing-value locations must be identical for the same explicitly selected records.');

    result = ecu.s3b.support.publish(result, options.OutputFolder);
end
