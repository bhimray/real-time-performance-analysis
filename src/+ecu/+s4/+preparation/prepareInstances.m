function artifact = prepareInstances(roundNumber, options)
%PREPAREINSTANCES Reuse the scenario generator with an explicit S4-only ID limit.
arguments
    roundNumber (1,1) double = 0
    options.OutputFolder (1,1) string = ""
end
cohort = ecu.s4.preparation.cohortIds(roundNumber);
scenarioConfig = scenario_config();
scenarioConfig.instances_per_family = 300;
instances = cell(height(cohort), 1);
for row = 1:height(cohort)
    instances{row} = ecu.scenario.gen_instance(1, cohort.Instance(row), scenarioConfig);
end
artifact = struct( ...
    'Cohort', ...
    cohort, ...
    'Instances', ...
    {instances}, ...
    'Round', ...
    roundNumber, ...
    'ScenarioConfig', ...
    scenarioConfig, ...
    'Scope', ...
    "Existing Family 1 draws/geometry retained; explicit instance-limit extension");
previousFile = fullfile(options.OutputFolder,"instance_library_v1.mat");
if strlength(options.OutputFolder) > 0 && isfile(previousFile)
    previous = ecu.s4.support.readArtifact(previousFile);

    assert(isequaln(previous.ScenarioConfig,scenarioConfig), ...
        'ecu:s4:ScenarioVersion', 'Existing library uses different scenario settings.');

    [present,oldRows] = ismember(cohort.Instance,previous.Cohort.Instance);
    for row = find(present).'
        assert(isequaln(instances{row},previous.Instances{oldRows(row)}), ...
            'ecu:s4:ScenarioChanged', 'Existing instance was changed; no overwrite allowed.');
    end
    artifact.Cohort = [previous.Cohort;cohort(~present,:)];
    artifact.Instances = [previous.Instances;instances(~present)];
end
ecu.s4.support.saveArtifact(options.OutputFolder, "instance_library_v1", artifact);
end
