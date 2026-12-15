function choice = chooseRoute(scores, primaryProfile)
%CHOOSEROUTE Select one campaign configuration after applicable A5 fallbacks.
choice = struct( ...
    'Status', ...
    "review_required", ...
    'Profile', ...
    "", ...
    'ReferenceRoot', ...
    "", ...
    'ReferenceRoute', ...
    "", ...
    'Reason', ...
    "Complete baseline and FUNNEL comparisons are required.");
primary = scores.Profile == primaryProfile;
baseline = scores.Route == "baseline";
funnel = primary & scores.Route == "funnel";
if nnz(baseline) ~= 2 || nnz(funnel) ~= 1 || ~all(scores.Complete)
    return
end
if scores.QpNonzeroFraction(funnel) > 0.01
    robust = primary & scores.Route == "funnel_robust";
    if nnz(robust) ~= 1
        choice.Reason = "FUNNEL exceeds 1% nonzero QP statuses; run the ROBUST fallback.";
        return
    end
    if scores.QpNonzeroFraction(robust) > 0.01 && ...
            nnz(primary & scores.Route == "funnel_robust_qp200") ~= 1
        choice.Reason = "ROBUST exceeds 1% nonzero QP statuses; run the QP-200 fallback.";
        return
    end
end
[~,order] = sortrows([-scores.Resolved,scores.MeanIterations],[1 2]);
best = order(1); % Stable input order breaks exact ties: baseline MIRROR first.
choice.Status = "selected";
choice.Profile = scores.Profile(best);
choice.ReferenceRoot = scores.ReferenceRoot(best);
choice.ReferenceRoute = scores.Route(best);
choice.Reason = "Applicable fallback work is complete; most resolved, then fewer mean iterations. No minimum resolution rate is claimed.";
end
