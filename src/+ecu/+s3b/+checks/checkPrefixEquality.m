function result = checkPrefixEquality(evidence, options)
    %CHECKPREFIXEQUALITY Compare cap-3/cap-10 stored prefixes with the corresponding cap-200 trajectory.
    arguments
        evidence (1,1) struct = struct()
        options.OutputFolder (1,1) string = ""
    end

    result = ecu.s3b.support.newResult("04", evidence, "Pairs");
    if result.Status == "blocked"
        result = ecu.s3b.support.publish(result, options.OutputFolder);
        return
    end


    pairs = evidence.Pairs;
    equal = true(numel(pairs), 2);
    covered = false(size(equal));
    for k = 1:numel(pairs)
        for j = 1:2
            cap = [3 10]; count = cap(j) + 1;
            short = pairs(k).Short{j}; long = pairs(k).Full;
            covered(k,j) = numel(long) >= count;
            count = min(count, numel(long));
            if numel(short) < count
                equal(k,j) = false;
                continue
            end
            for iteration = 1:count
                comparison = ecu.offline_analysis.compare_iterates(short{iteration}, long{iteration});
                equal(k,j) = equal(k,j) && comparison.Equal;
            end
        end
    end
    complete = ecu.s3b.support.cohortComplete(evidence, 5) && numel(pairs) == height(evidence.Metadata) && all(covered, 'all');
    result.Measurements = struct( ...
        'Equal', ...
        equal, ...
        'Covered', ...
        covered, ...
        'Caps', ...
        [3 10]);
    result = ecu.s3b.support.verdict( ...
        result, ...
        ~isempty(equal) && all(equal, 'all'), ...
        complete, ...
        'Compare genuine stored iterate prefixes including iteration zero; no cap-sweep reconstruction.');

    result = ecu.s3b.support.publish(result, options.OutputFolder);
end
