function summary = summarizeRateFits(fits)
%SUMMARIZERATEFITS Presentation tables from saved per-record fits; no refitting.
families = unique(string(fits.family),'stable');
fitRows = cell(numel(families),1);
metricRows = cell(0,1);
exclusionRows = cell(0,1);
metrics = ["qError","qResidual","firstRatio","r2Error","r2Residual"];
for index = 1:numel(families)
    family = families(index);
    data = fits(string(fits.family) == family,:);
    fitted = string(data.reason) == "fitted";
    total = height(data);
    flagged = data.basin_flag == 1;
    fitRows{index} = table(family,total,nnz(fitted),nnz(~fitted), ...
        nnz(fitted)/total,nnz(isfinite(data.basin_flag)),nnz(flagged)/total, ...
        VariableNames={'Family','TotalWarmSolves','FittedSolves','ExcludedSolves', ...
        'FittedSolveFraction','SolvesWithKnownBasinFlag','BasinFlaggedFractionAllSolves'});
    for metric = metrics
        % rho_1 is meaningful even when no valid four-point tail can be fitted.
        selected = fitted;
        cohort = "fitted_tail_rows";
        if metric == "firstRatio"
            selected = true(total,1);
            cohort = "all_warm_rows_with_finite_ratio";
        end
        finite = selected & isfinite(data.(metric));
        q = ecu.s4.statistics.quantile(data.(metric)(finite),[0.05 0.5 0.95]);
        count = nnz(finite);
        flaggedShare = NaN;
        if count > 0
            flaggedShare = nnz(finite & flagged)/count;
        end
        metricRows{end+1,1} = table(family,metric,cohort,count,q(1),q(2),q(3), ...
            nnz(finite & isfinite(data.basin_flag)),flaggedShare, ...
            VariableNames={'Family','Metric','SummaryPopulation','SolvesUsedForQuantiles','Percentile05','Median','Percentile95', ...
            'SolvesWithKnownBasinFlag','BasinFlaggedFractionSummarizedSolves'}); %#ok<AGROW>
    end
    reasons = unique(string(data.reason(~fitted)),'stable');
    for reason = reasons.'
        rejected = string(data.reason) == reason;
        exclusionRows{end+1,1} = table(family,reason,nnz(rejected), ...
            nnz(rejected)/total,nnz(rejected & isfinite(data.basin_flag)), ...
            nnz(rejected & flagged)/nnz(rejected), ...
            VariableNames={'Family','ExclusionReason','ExcludedSolves','ExcludedFractionAllWarmSolves', ...
            'SolvesWithKnownBasinFlag','BasinFlaggedFractionExcludedSolves'}); %#ok<AGROW>
    end
end
% Typed empty tables keep the CSV/schema available when no records are excluded.
fitSummary = table(strings(0,1),zeros(0,1),zeros(0,1),zeros(0,1),zeros(0,1), ...
    zeros(0,1),zeros(0,1),VariableNames={'Family','TotalWarmSolves','FittedSolves', ...
    'ExcludedSolves','FittedSolveFraction','SolvesWithKnownBasinFlag','BasinFlaggedFractionAllSolves'});
metricSummary = table(strings(0,1),strings(0,1),strings(0,1),zeros(0,1), ...
    zeros(0,1),zeros(0,1),zeros(0,1),zeros(0,1),zeros(0,1), ...
    VariableNames={'Family','Metric','SummaryPopulation','SolvesUsedForQuantiles','Percentile05','Median','Percentile95', ...
    'SolvesWithKnownBasinFlag','BasinFlaggedFractionSummarizedSolves'});
exclusionSummary = table(strings(0,1),strings(0,1),zeros(0,1),zeros(0,1), ...
    zeros(0,1),zeros(0,1),VariableNames={'Family','ExclusionReason','ExcludedSolves', ...
    'ExcludedFractionAllWarmSolves','SolvesWithKnownBasinFlag','BasinFlaggedFractionExcludedSolves'});
if ~isempty(fitRows)
    fitSummary = vertcat(fitRows{:});
end
if ~isempty(metricRows)
    metricSummary = vertcat(metricRows{:});
end
if ~isempty(exclusionRows)
    exclusionSummary = vertcat(exclusionRows{:});
end
summary = struct('FitSummary',fitSummary,'MetricSummary',metricSummary, ...
    'ExclusionSummary',exclusionSummary);
end
