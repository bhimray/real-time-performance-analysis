function selected = selectHTTarget(combined, target, fitSet)
%SELECTHTTARGET Select existing H-T scores, comparisons and models by target.
% Preserve fitted coefficients/scaling/penalties and bootstrap metadata exactly.
% This only partitions an artifact; it performs no fitting or file operations.
arguments
    combined (1,1) struct
    target (1,1) string {mustBeMember(target,["l_needed","l_needed_plus"])}
    fitSet (1,1) string = "F1"
end

assert(all(isfield(combined,{'Scores','Comparisons','Models'})) && ...
    istable(combined.Scores) && istable(combined.Comparisons) && ...
    iscell(combined.Models) && ...
    ismember('Target',combined.Scores.Properties.VariableNames) && ...
    ismember('Target',combined.Comparisons.Properties.VariableNames), ...
    'ecu:s4:HTTargetSchema', 'Expected H-T tables and models with Target identities.');

selected = combined;
selected.Scores = combined.Scores(string(combined.Scores.Target) == target,:);
selected.Comparisons = combined.Comparisons(string(combined.Comparisons.Target) == target,:);
keep = false(size(combined.Models));
for index = 1:numel(combined.Models)
    model = combined.Models{index};

    assert(isstruct(model) && isscalar(model) && isfield(model,'Target'), ...
        'ecu:s4:HTModelTarget', 'Every fitted model needs an explicit Target identity.');

    keep(index) = string(model.Target) == target;
end
selected.Models = combined.Models(keep);
% Partition newly recorded per-solve values as well as aggregate tables.
if isfield(combined,'Predictions')
    selected.Predictions = combined.Predictions(string(combined.Predictions.Target) == target,:);
    selected.Predictions.FitSet = repmat(fitSet,height(selected.Predictions),1);
end
selected.Target = target;
selected.FitSet = fitSet;
selected.Scores.FitSet = repmat(fitSet,height(selected.Scores),1);
selected.Comparisons.FitSet = repmat(fitSet,height(selected.Comparisons),1);
end
