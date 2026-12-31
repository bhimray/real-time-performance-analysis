function campaign = prepare_family1_campaign(options)
%PREPARE_FAMILY1_CAMPAIGN Export the six-state Family 1 lab acquisition campaign.
% Default: 20 training + 30 calibration instances, warm/cold, one run each = 100 jobs.
arguments
    options.LibraryFile (1,1) string = fullfile(ecu.io.dataRoot(), "S4", "F1", "dataset", "instances", "instance_library_v1.mat")
    options.TrainingIds (1,:) double = 1:20
    options.CalibrationIds (1,:) double = 151:180
    options.AcquisitionStarts (1,:) string = ["warm", "cold"]
    options.Repetitions (1,1) double {mustBeInteger, mustBePositive} = 1
    options.CampaignName (1,1) string = "six_state_20train_30cal"
    options.OutputFolder (1,1) string = fullfile(ecu.io.dataRoot(), "S4", "F1", "acquisition", ...
        "definitions", "six_state_20train_30cal")
end
% Reuse archived definitions; the source library and old campaigns remain unchanged.
library = ecu.s4.support.readArtifact(options.LibraryFile);
campaign = ecu.s4.preparation.prepareFamily1Campaign(library, ...
    TrainingIds=options.TrainingIds, CalibrationIds=options.CalibrationIds, ...
    AcquisitionStarts=options.AcquisitionStarts, Repetitions=options.Repetitions, ...
    ControllerConfig=controller_config(), CampaignName=options.CampaignName, OutputFolder=options.OutputFolder);
split = string({campaign.jobs.split});
start = string({campaign.jobs.acquisition_start});
instance = arrayfun(@(job) job.instance.instance_id, campaign.jobs);
rows = cell(2, 1);
names = ["training", "calibration"];
for group = 1:2
    selected = split == names(group);
    rows{group} = table(names(group), numel(unique(instance(selected))), ...
        nnz(selected & start == "warm"), nnz(selected & start == "cold"), nnz(selected), ...
        VariableNames={'Split', 'Instances', 'WarmJobs', 'ColdJobs', 'TotalJobs'});
end
fprintf('\nSix-state Family 1 acquisition plan (no applications contacted)\n');
disp(vertcat(rows{:}));
fprintf('Campaign: %s\n', fullfile(options.OutputFolder, 'campaign.json'));
end
