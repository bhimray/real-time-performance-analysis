function index = requireSelections(analysisRoot, options)
%REQUIRESELECTIONS Gate study runners on the frozen ten-recording/fifty-job cohort.
arguments
    analysisRoot (1,1) string
    options.RecordingsPerMode (1,1) double = 5
    options.SamplesPerRecording (1,1) double = 5
end
index = ecu.s4.analysis.readIndex(analysisRoot);

assert(height(index) == 2*options.RecordingsPerMode && ...
    nnz(index.SourceMode == "warm") == options.RecordingsPerMode && ...
    nnz(index.SourceMode == "cold") == options.RecordingsPerMode, ...
    'ecu:s4:SubsetCohort', 'Prepare exactly five warm and five cold source recordings.');

files = dir(fullfile(analysisRoot,'*','selection','*_selected_records.mat'));

assert(numel(files) == height(index), 'ecu:s4:SubsetCohort', ...
    'Unexpected selection folders exist; the study root must contain only the declared cohort.');

for row = 1:height(index)
    selection = ecu.s3b.preparation.loadStudySelection(fullfile(analysisRoot,index.Recording(row)));

    assert(numel(selection.Records) == options.SamplesPerRecording && ...
        selection.Recording == index.Recording(row) && ...
        selection.SourceFile == index.ReadableFile(row) && ...
        selection.SourceMode == index.SourceMode(row), ...
        'ecu:s4:SubsetSelection', 'Selection differs from the declared five-per-recording cohort.');
end
end
