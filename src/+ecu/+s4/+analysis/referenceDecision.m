function choice = referenceDecision(measurements)
%REFERENCEDECISION Gate the existing Check 10 recommendation before labels.
% Coverage/iteration scoring remains entirely in checkReferenceCoverage.
choice = struct();
choice.Status = "blocked";
choice.Profile = "";
choice.RecommendedProfile = "";
choice.Reason = "Both complete matching variant/start grids are required.";
required = {'CampaignChoice','PairedCoverageComplete','FallbackRequired'};
if ~all(isfield(measurements,required))
    return
end
variant = string(measurements.CampaignChoice);
if ~isscalar(variant) || ~ismember(variant,["MIRROR","PROJECT"])
    return
end
choice.RecommendedProfile = "reference_"+lower(variant);
if ~isequal(measurements.PairedCoverageComplete,true)
    return
end
if isequal(measurements.FallbackRequired,true)
    choice.Status = "review_required";
    choice.Reason = "Check 10 requests the campaign fallback route. Review the saved comparison before labels.";
elseif isequal(measurements.FallbackRequired,false)
    choice.Status = "selected";
    choice.Profile = choice.RecommendedProfile;
    choice.Reason = "One reference profile selected for the entire saved cohort.";
end
end
