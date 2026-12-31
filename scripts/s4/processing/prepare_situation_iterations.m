function result = prepare_situation_iterations(options)
%PREPARE_SITUATION_ITERATIONS Save Figure 2 points/medians from labels and trials.
arguments
    options.DatasetFile (1,1) string = fullfile(ecu.io.dataRoot(), "S4", "F1", "dataset", "dataset_v1.mat")
    options.StudyRoot (1,1) string = fullfile(ecu.io.dataRoot(), "S4", "F1", "studies")
    options.Cohort (1,1) string {mustBeMember(options.Cohort, ["development", "training", "calibration"])} = "development"
    options.MedianWindow (1,1) double {mustBeInteger, mustBePositive} = 21
    options.OutputFolder (1,1) string = fullfile(ecu.io.dataRoot(), "S4", "F1", "processing")
end
assert(mod(options.MedianWindow, 2) == 1, 'ecu:s4:SituationMedianWindow', 'Use an odd running-window size.');
% Join launch identities once; unavailable X values remain available to other panels.
dataset = ecu.s4.processing.loadDataset(options.DatasetFile);
data = ecu.s4.processing.joinDescriptors(dataset);
assert(all(string(data.family_labels) == string(data.family_descriptors)), ...
    'ecu:s4:SituationFamilyIdentity', 'Label and descriptor families disagree.');
data.family = string(data.family_labels);
if options.Cohort ~= "development"
    data = data(string(data.split) == options.Cohort, :);
end
assert(~isempty(data), 'ecu:s4:SituationEmpty', 'No records in the requested cohort.');
% Read current warm/cold returns; no solver calls or previous-solve substitutions.
evidence = ecu.s4.analysis.readCurrentActivity(data, dataset.Manifest, ...
    options.StudyRoot, string(dataset.ReferenceProfile));
data.current_noninactive_count = evidence.NoninactiveRows;
result = ecu.s4.processing.prepareSituationRows(data, Window=options.MedianWindow);
result.ActivityEvidence = evidence;
result.Cohort = options.Cohort;
result.Family = unique(string(data.family));
result.SourceFile = ecu.s4.support.dataPath(options.DatasetFile, Relative=true);
result.ReferenceProfile = string(dataset.ReferenceProfile);
result.ActivityScope = "Current online returned X/U/slacks; stages 0:N-1 input/nonlinear rows, no terminal rows; no reference/last-usable substitution.";
fprintf('\nFigure 2 | %s | %s | running window: %d records (ties may expand)\n', ...
    result.Family, result.Cohort, result.MedianWindow);
disp(result.Coverage);
fprintf('%s\n%s\n', result.MedianRule, result.Weighting);
% Save derived tables separately; original dataset, descriptors and trials stay intact.
ecu.s4.support.saveArtifact(options.OutputFolder, "situation_iterations_" + options.Cohort, result);
end
