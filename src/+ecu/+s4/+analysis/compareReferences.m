function choice = compareReferences(analysisRoot)
%COMPAREREFERENCES Reuse Check 10 on both saved variants before selecting labels.
% No solver is called. Failed/missing trials and unknown activity remain visible.
ecu.s4.analysis.requireSelections(analysisRoot);
summary = ecu.s3b.checks.runReferenceCoverageCheck( ...
    analysisRoot, ...
    StudyFolder=analysisRoot, ...
    OutputFolder=analysisRoot);
document = jsondecode(fileread(summary.OutputFile(1)));
measurements = document.Measurements;
choice = ecu.s4.analysis.referenceDecision(measurements);
choice.ComparisonFile = summary.OutputFile(1);
choice.Rule = "Existing Check 10: most resolved, then fewer mean iterations; exact tie MIRROR.";
files = dir(fullfile(analysisRoot,'*','selection','*_selected_records.mat'));
selectionFiles = strings(numel(files),1);
for index = 1:numel(files)
    selectionFiles(index) = fullfile(files(index).folder,files(index).name);
end
references = string(document.Provenance.InputFiles);
references = references(:);
files = [selectionFiles;references];
bytes = nan(numel(files),1);
modified = bytes;
for index = 1:numel(files)
    entry = dir(files(index));
    if isscalar(entry)
        bytes(index) = entry.bytes;
        modified(index) = entry.datenum;
    end
end
choice.InputFiles = table( ...
    files, ...
    bytes, ...
    modified, ...
    VariableNames={'File','Bytes','Modified'});
folder = fullfile(analysisRoot,'reference_comparison');
ecu.s4.support.saveArtifact(folder,'reference_choice',choice);

fprintf('Reference decision: %s | %s | %s\n',choice.Status,choice.Profile,choice.Reason);
end
