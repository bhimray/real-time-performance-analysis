function report(data, root)
%REPORT Write a compact review table with explicit denominators and exclusions.
folder = fullfile(root,"reports");
if ~isfolder(folder)
    mkdir(folder);
end
fid = fopen(fullfile(folder,"coupling_report.md"),'w','n','UTF-8');
assert(fid >= 0);
cleanup = onCleanup(@() fclose(fid));
fprintf(fid,'# S5 paired interventions\n\n');
fprintf(fid,'Desktop A6, N=%d. %d selected records, %d completed, %d exclusion events.\n\n', ...
    data.Selection.Identity.Config.N,height(data.Selection.Records), ...
    numel(unique(data.PriorCaps.RecordID)),height(data.Exclusions));
fprintf(fid,'Use only as a pipeline check when the selected cohort is incomplete or comes from one trajectory.\n\n');
fprintf(fid,'Immediate obstacle forecasts, speed and bounds were checked against the logged next job.\n\n');
fprintf(fid,'Pooled primary counts for binding pairs with matching references. Intervals resample trajectories and require at least two represented trajectories.\n\n');
fprintf(fid,'| Cap | Variant | Pairs | Resolved | Median absolute change | 95%% CI | Conservative range |\n');
fprintf(fid,'|---|---|---|---|---|---|---|\n');
s = data.Summary;
s = s(s.Family == 0 & s.Stratum == "all" & s.Cohort == "binding_same" & ...
    s.Label == "primary" & s.Offset == 1,:);
for i = 1:height(s)
    upper = sprintf('%g',s.UpperMedian(i));
    if isinf(s.UpperMedian(i))
        upper = "no finite upper end";
    end
    fprintf(fid,'| %d | %s | %d | %d | %g | [%g, %g] | [%g, %s] |\n', ...
        s.PriorCap(i),s.Variant(i),s.Pairs(i),s.Resolved(i),s.MedianAbs(i), ...
        s.CI_low(i),s.CI_high(i),s.LowerMedian(i),upper);
end
fprintf(fid,'\nNaN means unavailable. See [all groups](../statistics/coupling_summary.csv), ');
fprintf(fid,'[reference changes](../tables/reference_mismatches.csv) and [exclusions](../tables/exclusions.csv).\n');
end
