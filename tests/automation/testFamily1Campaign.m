function tests = testFamily1Campaign
%TESTFAMILY1CAMPAIGN Verify cohort extension, archived definitions and solver units.
tests = functiontests(localfunctions);
end

function testFullRequestedCohortAndExistingDefinitions(testCase)
config = scenario_config();
config.instances_per_family = 300;
instance = ecu.scenario.gen_instance(1, 1, config);
library = struct('Cohort', table(1, "training", VariableNames={'Instance', 'Split'}), ...
    'Instances', {{instance}}, 'ScenarioConfig', config);
campaign = ecu.s4.preparation.prepareFamily1Campaign(library);
verifyEqual(testCase, numel(campaign.jobs), 100);
ids = arrayfun(@(job) job.instance.instance_id, campaign.jobs);
splits = string({campaign.jobs.split});
verifyEqual(testCase, numel(unique(ids(splits == "training"))), 20);
verifyEqual(testCase, numel(unique(ids(splits == "calibration"))), 30);
verifyEqual(testCase, campaign.jobs(1).instance, instance);
verifyEqual(testCase, campaign.jobs(end).instance.instance_id, 180);
verifyEqual(testCase, campaign.controller_contract.state_dimension, 6);
verifyEqual(testCase, campaign.controller_contract.solver_input_units, "normalized");
verifyEqual(testCase, campaign.controller_contract.physical_input_scale, [9000; 9000; 6000]);
end

function testSmallPilotAndInvalidSplit(testCase)
config = scenario_config();
config.instances_per_family = 300;
library = struct('Cohort', table(1, "training", VariableNames={'Instance', 'Split'}), ...
    'Instances', {{ecu.scenario.gen_instance(1, 1, config)}}, 'ScenarioConfig', config);
campaign = ecu.s4.preparation.prepareFamily1Campaign(library, TrainingIds=1, CalibrationIds=151);
verifyEqual(testCase, numel(campaign.jobs), 4);
verifyError(testCase, @() ecu.s4.preparation.prepareFamily1Campaign(library, ...
    CalibrationIds=20), 'ecu:automation:RequestedCohort');
end
