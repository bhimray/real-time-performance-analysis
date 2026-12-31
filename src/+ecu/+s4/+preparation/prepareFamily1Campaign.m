function campaign = prepareFamily1Campaign(library, options)
%PREPAREFAMILY1CAMPAIGN Prepare 20 training/30 calibration instances by default.
% Existing definitions are reused; missing requested IDs are explicitly generated
% with the archived scenario configuration. No target or solver calls occur.
arguments
    library (1,1) struct
    options.TrainingIds (1,:) double {mustBeInteger, mustBePositive} = 1:20
    options.CalibrationIds (1,:) double {mustBeInteger, mustBePositive} = 151:180
    options.AcquisitionStarts (1,:) string = ["warm", "cold"]
    options.Repetitions (1,1) double {mustBeInteger, mustBePositive} = 1
    options.ControllerConfig (1,1) struct = controller_config()
    options.OutputFolder (1,1) string = ""
    options.CampaignName (1,1) string = "six_state_20train_30cal"
end
assert(all(isfield(library, {'Cohort', 'Instances', 'ScenarioConfig'})), ...
    'ecu:automation:SourceLibrary', 'Require the saved instance library and its scenario configuration.');
ids = [options.TrainingIds, options.CalibrationIds];
assert(~isempty(options.TrainingIds) && ~isempty(options.CalibrationIds) && ...
    all(options.TrainingIds <= 150) && all(options.CalibrationIds >= 151 & options.CalibrationIds <= 200) && ...
    numel(unique(ids)) == numel(ids), 'ecu:automation:RequestedCohort', ...
    'Supply distinct training IDs in 1:150 and calibration IDs in 151:200.');
assert(numel(unique(library.Cohort.Instance)) == height(library.Cohort) && ...
    height(library.Cohort) == numel(library.Instances), ...
    'ecu:automation:SourceLibrary', 'Library identities must be unique and match its definitions.');
config = options.ControllerConfig;
ecu.control.validate_config(config);
selected = struct();
selected.Cohort = table(ids.', [repmat("training", numel(options.TrainingIds), 1); ...
    repmat("calibration", numel(options.CalibrationIds), 1)], VariableNames={'Instance', 'Split'});
selected.Instances = cell(numel(ids), 1);
for row = 1:numel(ids)
    existing = find(library.Cohort.Instance == ids(row));
    if isempty(existing)
        % Explicit cohort extension uses the archived generator settings, not new defaults.
        selected.Instances{row} = ecu.scenario.gen_instance(1, ids(row), library.ScenarioConfig);
    else
        selected.Instances{row} = library.Instances{existing};
        assert(string(library.Cohort.Split(existing)) == selected.Cohort.Split(row), ...
            'ecu:automation:SourceSplit', 'Archived instance split disagrees with the requested cohort.');
    end
end
% Export finite warm/cold jobs with physical scene settings and an explicit solver contract.
campaign = ecu.s4.preparation.exportCampaign(selected, ...
    AcquisitionStarts=options.AcquisitionStarts, Repetitions=options.Repetitions, ...
    ControllerConfig=config, AcquisitionSubfolder=options.CampaignName, OutputFolder=options.OutputFolder);
end
