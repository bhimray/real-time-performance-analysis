function summary = summarizeStateDependence(analysis, options)
%SUMMARIZESTATEDEPENDENCE Display/export existing A16 results, without refitting.
% analysis: saved htf_analysis artifact with HT/HF Scores and Comparisons.
% summary: compact presentation tables; underlying numeric values are unchanged.
arguments
    analysis (1,1) struct
    options.DisplaySummary (1,1) logical = true
end
assert(all(isfield(analysis,{'HT','HF'})), ...
    'ecu:s4:A16SummarySchema','Expected an htf_analysis artifact with HT and HF.');

%% Compact model MAEs, with warm/cold and full/hard cohorts kept separate
ht = analysis.HT.Scores;
primary = compactHT(ht(string(ht.Target) == "l_needed",:));
secondary = compactHT(ht(string(ht.Target) == "l_needed_plus",:));
comparisonColumns = {'Start','Target','RestrictToLNeededPlusGE2','Comparison', ...
    'MAEReduction','MAEReductionLower95','MAEReductionUpper95', ...
    'PracticalThreshold','PracticalEffect'};
htComparisons = analysis.HT.Comparisons(:,comparisonColumns);
cohortColumns = {'Start','Target','RestrictToLNeededPlusGE2', ...
    'TrainingRows','CalibrationRows','TrainingTrajectories','CalibrationTrajectories', ...
    'TrainingDescriptorRowsExcluded','CalibrationDescriptorRowsExcluded', ...
    'LowerBoundFraction','UnresolvedFraction'};
% The constant baseline uses the same included cohort as DS0/DS1/DS2.
htCohorts = ht(string(ht.Model) == "constant",cohortColumns);

%% Preserve bootstrap intervals and the price-degeneracy flag in H-F results
hfColumns = {'Start','Price','Model','BudgetMismatchRate', ...
    'BudgetMismatchRateLower95','BudgetMismatchRateUpper95', ...
    'MeanRegret','RegretLower95','RegretUpper95','OptimalBudgetDominatesOver90Pct'};
hfScores = analysis.HF.Scores(:,hfColumns);
hfComparisons = analysis.HF.Comparisons;
hfCohortColumns = {'Start','CalibrationRows','DescriptorRowsExcluded', ...
    'UnresolvedExcluded','ExternalIncluded'};
hfCohorts = unique(analysis.HF.Scores(:,hfCohortColumns),'rows','stable');
summary = struct('HTPrimaryMAE',primary,'HTSecondaryMAE',secondary, ...
    'HTComparisons',htComparisons,'HTCohorts',htCohorts, ...
    'HFScores',hfScores,'HFComparisons',hfComparisons,'HFCohorts',hfCohorts, ...
    'Scope',"Family 1 development: fit on training IDs, report on calibration IDs", ...
    'Note',"Summary of existing fits; no new fits, bootstrap draws or PI verdicts.");
if ~options.DisplaySummary
    return
end
fprintf('\nS4 / A16 - Family 1 development results\n');
fprintf('H-T: calibration MAE in SQP iterations; lower is better.\n');
fprintf('Primary target: l_needed (iteration zero permitted)\n');
disp(summary.HTPrimaryMAE);
fprintf('Secondary target: l_needed_plus (positive-iteration definition)\n');
disp(summary.HTSecondaryMAE);
fprintf('H-T paired MAE reductions: positive means improvement.\n');
fprintf('PracticalEffect applies the saved threshold and bootstrap interval test.\n');
for target = ["l_needed","l_needed_plus"]
    fprintf('Target: %s\n',target);
    disp(summary.HTComparisons(string(summary.HTComparisons.Target) == target,:));
end
fprintf('H-T included cohorts, descriptor exclusions and calibration label-status fractions\n');
disp(summary.HTCohorts);
fprintf('H-F: mismatch is a fraction, regret is input-error-plus-effort cost; lower is better.\n');
for start = ["warm","cold"]
    fprintf('H-F %s starts: scores and 95%% bootstrap intervals\n',start);
    disp(summary.HFScores(string(summary.HFScores.Start) == start,:));
    fprintf('H-F %s starts: paired reductions (positive means improvement)\n',start);
    disp(summary.HFComparisons(string(summary.HFComparisons.Start) == start,:));
end
fprintf('H-F cohort: exclusions count both training and calibration rows.\n');
disp(summary.HFCohorts);
fprintf('Hard subset means l_needed_plus >= 2; other rows use the full eligible cohort.\n');
fprintf('OptimalBudgetDominatesOver90Pct flags prices dominated by one measured choice.\n');
fprintf('Bootstrap: %d trajectory resamples; seed %d.\n', ...
    analysis.HT.BootstrapResamples,analysis.HT.BootstrapSeed);
fprintf('Linear-model non-improvement is not evidence against state dependence.\n');
fprintf('F1 development results do not establish F2-F4, pooled or evaluation results.\n');
end

function compact = compactHT(scores)
% Pivot four model MAEs only; retain source counts and never aggregate cohorts.
keys = {'Start','Target','RestrictToLNeededPlusGE2'};
compact = unique(scores(:,keys),'rows','stable');
compact.TrainingRows = zeros(height(compact),1);
compact.CalibrationRows = zeros(height(compact),1);
models = ["constant","DS0","DS1","DS2"];
columns = ["ConstantMAE","DS0MAE","DS1MAE","DS2MAE"];
for column = columns
    compact.(column) = nan(height(compact),1);
end
for row = 1:height(compact)
    same = string(scores.Start) == string(compact.Start(row)) & ...
        string(scores.Target) == string(compact.Target(row)) & ...
        scores.RestrictToLNeededPlusGE2 == compact.RestrictToLNeededPlusGE2(row);
    group = scores(same,:);
    assert(height(group) == 4 && numel(unique(string(group.Model))) == 4 && ...
        isscalar(unique(group.TrainingRows)) && ...
        isscalar(unique(group.CalibrationRows)), ...
        'ecu:s4:A16SummaryCohort','Expected four models on one common H-T cohort.');
    compact.TrainingRows(row) = group.TrainingRows(1);
    compact.CalibrationRows(row) = group.CalibrationRows(1);
    for index = 1:numel(models)
        selected = string(group.Model) == models(index);
        assert(nnz(selected) == 1,'ecu:s4:A16SummaryModel', ...
            'Missing or duplicate H-T model: %s.',models(index));
        compact.(columns(index))(row) = group.MAE(selected);
    end
end
end
