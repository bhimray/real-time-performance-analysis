% Generate A9 labels for all saved warm/cold pairs in the selected recordings.
% This script reads saved references. It does not call a solver.
studyFolder = fileparts(mfilename('fullpath'));
projectRoot = fileparts(fileparts(fileparts(studyFolder)));
addpath(fullfile(projectRoot, 'src'));

recordingNumbers = 30:40;
referenceFileName = "reference_mirror.mat"; % Use "reference_project.mat" for PROJECT.
resultsFolder = fullfile(projectRoot, 'results', 'VEOS', 'S3B');

for recordingNumber = recordingNumbers
    pattern = sprintf('rec1_%03d_*', recordingNumber);
    recordingFolders = dir(fullfile(resultsFolder, pattern));
    names = string({recordingFolders.name});
    recordingFolders = recordingFolders([recordingFolders.isdir] & ...
        (endsWith(names, "_warm") | endsWith(names, "_cold")));
    if isempty(recordingFolders)
        warning('No VEOS result folder found for recording %03d.', recordingNumber);
        continue
    end

    for recording = recordingFolders.'
        recordingFolder = fullfile(recording.folder, recording.name);
        referenceFile = fullfile(recordingFolder, referenceFileName);
        if ~isfile(referenceFile)
            warning('Saved reference file not found: %s', referenceFile);
            continue
        end
        try
            label_recording(referenceFile, recordingFolder, string(recording.name));
        catch exception
            warning('%s: %s', recording.name, exception.message);
        end
    end
end

function label_recording(referenceFile, recordingFolder, recordingName)
saved = load(referenceFile, 'study');
study = saved.study;
summary = study.Summary;
start = string(summary.Start);
solveIndices = unique(summary.SolveIndex, 'stable');
assert(~isempty(solveIndices), 'The saved reference file contains no solves.');

labelRows = cell(numel(solveIndices), 1);
histories = cell(numel(solveIndices), 1);
labelSummary = table(solveIndices, zeros(size(solveIndices)), strings(size(solveIndices)), ...
    'VariableNames', {'SolveIndex', 'LabelRows', 'Error'});

for k = 1:numel(solveIndices)
    solveIndex = solveIndices(k);
    warmRow = find(summary.SolveIndex == solveIndex & start == "warm");
    coldRow = find(summary.SolveIndex == solveIndex & start == "cold");
    if ~isscalar(warmRow) || ~isscalar(coldRow)
        labelSummary.Error(k) = "Expected one saved warm row and one saved cold row.";
        continue
    end

    try
        pairRows = [warmRow; coldRow];
        errors = string(summary.Error(pairRows));
        assert(all(errors == ""), 'Reference processing error: %s', strjoin(errors(errors ~= ""), " | "));
        warm = study.Results{warmRow};
        cold = study.Results{coldRow};
        assert(~isempty(warm) && ~isempty(cold), 'Missing saved warm or cold attempt.');
        % A saved unresolved attempt is valid input and keeps its unresolved label.
        [labelRows{k}, histories{k}] = ecu.offline_analysis.make_labels(warm, cold);
        labelSummary.LabelRows(k) = height(labelRows{k});
    catch exception
        labelSummary.Error(k) = string(exception.message);
    end
end

hasLabels = labelSummary.LabelRows > 0;
labels = table();
if any(hasLabels)
    labels = vertcat(labelRows{hasLabels});
end

solverOptions = study.SolverOptions;
[~, referenceStem] = fileparts(referenceFile);
outputFile = fullfile(recordingFolder, "labels_" + referenceStem + ".mat");
save(outputFile, 'labels', 'histories', 'labelSummary', 'recordingName', ...
    'referenceFile', 'solverOptions', '-v7.3');
fprintf('%s | %d solves in reference file | %d labeled | %d with processing errors\n', ...
    recordingName, height(labelSummary), nnz(hasLabels), nnz(~hasLabels));
if any(hasLabels)
    disp(groupsummary(labels, {'start', 'l_needed_status'}));
end
if any(~hasLabels)
    disp(labelSummary(~hasLabels, :));
end
fprintf('Saved %s\n', outputFile);
end
