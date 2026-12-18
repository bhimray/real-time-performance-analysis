function result = checkReferenceContraction(evidence, options)
    %CHECKREFERENCECONTRACTION Report ten active-obstacle refinement histories without inventing a performance threshold.
    arguments
        evidence (1,1) struct = struct()
        options.OutputFolder (1,1) string = ""
    end

    result = ecu.s3b.support.newResult("12b", evidence, ["Residuals","ObstacleActive"]);
    if result.Status == "blocked"
        result = ecu.s3b.support.publish(result, options.OutputFolder);
        return
    end


    residuals = evidence.Residuals;
    iterations = NaN(numel(residuals), 1); contraction = iterations;
    eligible = logical(evidence.ObstacleActive(:));
    for k = 1:numel(residuals)
        r = residuals{k};
        if isempty(r)
            continue
        end
        maximum = max(abs(r(:,2:5)), [], 2);
        iterations(k) = r(end,1);
        ratios = maximum(2:end) ./ maximum(1:end-1);
        ratios = ratios(isfinite(ratios));
        if ~isempty(ratios)
            contraction(k) = mean(ratios);
        end
    end
    complete = nnz(eligible) >= 10 && all(isfinite(iterations(eligible)) & isfinite(contraction(eligible)));
    result.Measurements = struct('Iterations', iterations, 'MeanContraction', contraction, 'Eligible', eligible);
    result = ecu.s3b.support.verdict(result, true, complete, ...
        'Descriptive report only: no contraction-rate pass threshold is specified.');

    result = ecu.s3b.support.publish(result, options.OutputFolder);
end
