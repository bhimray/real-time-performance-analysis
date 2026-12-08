function result = checkResidualMapping(evidence, options)
    %CHECKRESIDUALMAPPING Check first-converged-iterate stopping with explicit status-4 stale-row exclusion.
    arguments
        evidence (1,1) struct = struct()
        options.OutputFolder (1,1) string = ""
    end

    result = ecu.s3b.support.newResult("09", evidence, ["Statistics","Tolerances","Statuses","Iterations"]);
    if result.Status == "blocked"
        result = ecu.s3b.support.publish(result, options.OutputFolder);
        return
    end


    stats = evidence.Statistics;
    matches = false(numel(stats), 1);
    covered = false(size(matches));
    diagnostic = cell(size(stats)); stopping = cell(size(stats));
    tol = evidence.Tolerances(:).';

    assert(numel(tol) == 4 && all(isfinite(tol) & tol > 0), ...
        'ecu:s3b:Tolerances', 'Four positive stopping tolerances are required.');

    for k = 1:numel(stats)
        s = stats{k};
        if isempty(s) || size(s, 2) < 5
            continue
        end
        if any(diff(s(:,1)) ~= 1) || s(1,1) ~= 0
            continue
        end
        if evidence.Statuses(k) == 4
            s = s(s(:,1) < evidence.Iterations(k), :);
        end
        if isempty(s) || any(~isfinite(s(:,2:5)), 'all') || ...
                ~ismember(evidence.Statuses(k), [0 1 2 3 4 6 7 8 9])
            continue
        end
        covered(k) = true;
        diagnostic{k} = max(abs(s(:,2:5)), [], 2);
        stopping{k} = max(abs(s(:,2:5)) ./ tol, [], 2);
        first = find(stopping{k} <= 1 & all(isfinite(s(:,2:5)), 2), 1);
        if isempty(first)
            matches(k) = evidence.Statuses(k) ~= 0;
        else
            matches(k) = evidence.Statuses(k) == 0 && s(first,1) == evidence.Iterations(k);
        end
    end
    result.Measurements = struct('MappingMatches', matches, 'Covered', covered, ...
        'DiagnosticResidual', {diagnostic}, 'StoppingResidual', {stopping}, 'Scales', ones(1,4));
    result = ecu.s3b.support.verdict(result, all(matches(covered)), ...
        numel(stats) >= 20 && all(covered) && any(evidence.Statuses == 0), 'Fixed diagnostic scales are independent of the stopping tolerances.');

    result = ecu.s3b.support.publish(result, options.OutputFolder);
end
