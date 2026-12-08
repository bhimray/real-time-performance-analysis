function result = checkReferenceSpeed(evidence, options)
    %CHECKREFERENCESPEED Check ten inactive-obstacle reference continuations against five iterations.
    arguments
        evidence (1,1) struct = struct()
        options.OutputFolder (1,1) string = ""
    end

    result = ecu.s3b.support.newResult("12a", evidence, ["Residuals","OnlineStatus","ObstacleActive"]);
    if result.Status == "blocked"
        result = ecu.s3b.support.publish(result, options.OutputFolder);
        return
    end


    residuals = evidence.Residuals;
    iterations = NaN(numel(residuals), 1);
    eligible = evidence.OnlineStatus(:) == 0 & ~evidence.ObstacleActive(:);
    for k = 1:numel(residuals)
        r = residuals{k};
        if isempty(r)
            continue
        end
        maximum = max(abs(r(:,2:5)), [], 2);
        first = find(maximum <= 1e-10 & all(isfinite(r(:,2:5)), 2), 1);
        if ~isempty(first)
            iterations(k) = r(first,1);
        end
    end
    result.Measurements = struct('IterationsToTolerance', iterations, 'Eligible', eligible);
    result = ecu.s3b.support.verdict(result, all(iterations(eligible) <= 5), ...
        nnz(eligible) >= 10, 'Refine from the converged online result; stop investigation on a >5 iteration result.');

    result = ecu.s3b.support.publish(result, options.OutputFolder);
end
