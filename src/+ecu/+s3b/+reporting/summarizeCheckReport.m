function text = summarizeCheckReport(check)
%SUMMARIZECHECKREPORT Describe existing measurements; never run numerical studies.
m = check.Measurements;
parts = strings(0,1);
if isfield(m,'SelectedRecordCount')
    parts(end+1) = "selected="+m.SelectedRecordCount;
end
if isfield(m,'Eligible')
    eligible = logical(m.Eligible(:));
    parts(end+1) = "eligible="+nnz(eligible);
else
    eligible = false(0,1);
end
switch check.CheckId
    case "02"
        for name = ["Status","Iterations","ElapsedTime_s","Overrun_s","SolverTime_s","SolverOverrun_s"]
            if isfield(m,name)
                parts(end+1) = name+"="+string(m.(name)); %#ok<AGROW>
            end
        end
        if isfield(m,'Usability') && isfield(m.Usability,'Usable')
            parts(end+1) = "usable="+string(m.Usability.Usable);
        end
    case "08"
        if isfield(m,'RelativeError')
            values = m.RelativeError(:);
            values = values(isfinite(values));
            if ~isempty(values)
                parts(end+1) = "max relative error="+string(max(values));
            end
        end
    case "10"
        if isfield(m,'CampaignChoice')
            choice = string(m.CampaignChoice);
            if strlength(choice) == 0
                choice = "not established";
            end
            parts(end+1) = "reference choice="+choice;
        end
        if isfield(m,'PairedCoverageComplete')
            parts(end+1) = "paired coverage complete="+string(m.PairedCoverageComplete);
        end
    case "11"
        if isfield(m,'CheckKind')
            parts(end+1) = string(m.CheckKind);
        end
        for name = ["MaxConversionError_mps","ComparedSamples","NonfiniteSamples","ConversionTolerance_mps"]
            if isfield(m,name)
                parts(end+1) = name+"="+string(m.(name)); %#ok<AGROW>
            end
        end
    case "12a"
        if isfield(m,'IterationsToTolerance') && numel(eligible) == numel(m.IterationsToTolerance)
            values = m.IterationsToTolerance(:);
            parts(end+1) = ">5 iterations="+nnz(eligible & values > 5);
            parts(end+1) = "no saved tolerance hit="+nnz(eligible & ~isfinite(values));
            values = values(eligible & isfinite(values));
            if ~isempty(values)
                parts(end+1) = "max iterations="+max(values);
            end
        end
end
for name = ["HardRecords","Identical","Equal","VariantFailure","MappingMatches","Covered"]
    if isfield(m,name) && (isnumeric(m.(name)) || islogical(m.(name)))
        values = m.(name);
        if isscalar(values)
            parts(end+1) = name+"="+string(values); %#ok<AGROW>
        else
            parts(end+1) = name+" true="+nnz(values)+"/"+numel(values); %#ok<AGROW>
        end
    end
end
if isfield(m,'InputErrors')
    parts(end+1) = "input issues="+numel(m.InputErrors);
end
text = strjoin(parts,'; ');
if strlength(text) == 0
    text = "No numerical summary field available; see saved evidence.";
end
end
