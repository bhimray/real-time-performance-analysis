function result = table1_summary(options)
%TABLE1_SUMMARY Log and save comparable Table 1 panels from dataset_v1 labels.
arguments
    options.DatasetFile (1,1) string = fullfile(ecu.io.dataRoot(), "S4", "F1", "dataset", "dataset_v1.mat")
    options.Cohort (1,1) string {mustBeMember(options.Cohort, ...
        ["development", "training", "calibration"])} = "development"
    options.OutputFolder (1,1) string = fullfile(ecu.io.dataRoot(), "S4", "F1", "processing")
    options.DisplaySummary (1,1) logical = true
end
% Read the saved development labels; no solver, reference or descriptor regeneration.
dataset = ecu.s4.processing.loadDataset(options.DatasetFile);
% Log exact-count statistics beside status/reason/branch/basin count-percent tables.
result = ecu.s4.processing.summarizeTable1(dataset.Labels, Cohort=options.Cohort, ...
    DisplaySummary=options.DisplaySummary, OutputFolder=options.OutputFolder);
end
