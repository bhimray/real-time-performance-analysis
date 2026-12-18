function result = checkCostValue(evidence, options)
    %CHECKCOSTVALUE Check physical-unit cost without changing the online weights or solver units.
    arguments
        evidence (1,1) struct = struct()
        options.OutputFolder (1,1) string = ""
    end

    result = ecu.s3b.support.newResult("07", evidence, ["PhysicalY","PhysicalReference","PhysicalW","MeasuredCost","CostScaling","N","CondensingN","TerminalWeight","Slack"]);
    if result.Status == "blocked"
        result = ecu.s3b.support.publish(result, options.OutputFolder);
        return
    end


    d = evidence.PhysicalY(:) - evidence.PhysicalReference(:);
    expected = 0.5 * d.' * evidence.PhysicalW * d; %% cost 1/2 (y- y_ref)^2 * W
    error = abs(evidence.MeasuredCost - expected);
    relative = error / max(abs(expected), realmin); % what is this realmin??
    passed = isfinite(relative) && relative <= 1e-12 && ...
        evidence.N == 1 && evidence.CondensingN == 1 && ...
        all(evidence.TerminalWeight == 0, 'all') && all(evidence.Slack == 0, 'all') && ...
        ~isempty(evidence.CostScaling) && all(isfinite(evidence.CostScaling));
    result.Measurements = struct('ExpectedCost', expected, 'MeasuredCost', evidence.MeasuredCost, ...
        'RelativeError', relative, 'CostScaling', evidence.CostScaling);
    complete = isfield(evidence, 'VariantIdentity') && isfield(evidence, 'UnitsEvidence');
    result = ecu.s3b.support.verdict(result, passed, complete, ...
        'Physical-unit hand cost versus get_cost after reset/set, without solving, on the N=1 test variant.');

    result = ecu.s3b.support.publish(result, options.OutputFolder);
end
