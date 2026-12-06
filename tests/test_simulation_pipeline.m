function test_simulation_pipeline(projectRoot)
%TEST_SIMULATION_PIPELINE Exercise multirate extraction and offline artifacts.
arguments
    projectRoot (1,1) string = string(currentProject().RootFolder)
end
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'src'));
addpath(fullfile(projectRoot,'src'),fullfile(projectRoot,'config'));
% Restore staged packages to first position after adding the production root.
addpath(fullfile(root,'src'),'-begin');

config = struct('N',2,'nx',5,'nu',3,'np',19,'max_iter',4);
contract = ecu.simulation.signal_contract(config);
dataset = Simulink.SimulationData.Dataset;
controllerTime = (0:0.05:0.1).';
plantTime = (0:0.001:0.1).';
groups = struct();
for index = 1:height(contract)
    path = split(string(contract.source{index}),'.');
    if numel(path) == 1 && path == "plant_state"
        continue;
    end
    components = contract.components(index);
    if components == 0
        components = 2;
    end
    values = zeros(numel(controllerTime),components);
    if string(contract.id{index}) == "execution.cap"
        values(:) = 4;
    elseif string(contract.id{index}) == "execution.enable"
        values(:) = 1;
    elseif string(contract.id{index}) == "controller.solver.history_length"
        values(:) = 3;
    end
    if numel(path) == 1
        groups.(path(1)) = timeseries(values,controllerTime);
    else
        groups.(path(1)).(path(2)) = timeseries(values,controllerTime);
    end
end
% Exercise a matrix-valued leaf with time in the final dimension.
groups.solver_outputs.residual_history = timeseries( ...
    reshape(1:60,4,5,3),controllerTime,'IsTimeFirst',false);
groups.plant_state = timeseries(zeros(numel(plantTime),7),plantTime);
names = fieldnames(groups);
for index = 1:numel(names)
    item = Simulink.SimulationData.Signal;
    item.Name = names{index};
    item.Values = groups.(names{index});
    dataset = dataset.addElement(item);
end
[signals,availability] = ecu.simulation.extract_logs(dataset,contract,0.1);
assert(all(availability.available),strjoin(availability.reason,newline));
run = struct('id','synthetic','config',config,'signals',signals);
x = ecu.analysis.get_signal(run,"controller.measurement.x");
assert(isequal(size(x.values),[5 2]));
assert(isequal(x.time_s,[0 0.05]));
state = ecu.analysis.get_signal(run,"vehicle.state");
assert(isequal(size(state.values),[7 101]));
history = ecu.analysis.get_history(run,1);
assert(isequal(size(history.residuals),[4 2]));
assert(isequal(history.initial_residuals,(1:4).'));

plan.channels = contract;
plan.options.LoggingProfile = "research";
plan.options.StopTime = 0.1;
plan.options.IterationCap = 4;
plan.plant_step_s = 0.001;
plan.controller_period_s = 0.05;
plan.variables.plantInitialState = zeros(7,1);
plan.config = config;
report = ecu.simulation.validate_run(run,plan,availability);
assert(report.passed,strjoin(report.issues,newline));
availability.available(2) = false;
report = ecu.simulation.validate_run(run,plan,availability);
assert(~report.passed,'Missing measurement was not detected.');

folder = fullfile(tempdir,['ecu_pipeline_test_',char(java.util.UUID.randomUUID())]);
mkdir(folder);
runFile = fullfile(folder,'run.mat');
save(runFile,'run');
ecu.simulation.export_csv(run,fullfile(folder,'controller.csv'));
artifact = ecu.analysis.plot_signals(string(runFile), ...
    ["vehicle.lateral_error","controller.measurement.e"], ...
    OutputRoot=string(fullfile(folder,'analysis')));
assert(isfile(artifact.image));
assert(isfile(fullfile(artifact.directory,'plot_manifest.json')));
assert(strcmp(ecu.simulation.file_hash(runFile),ecu.logging.file_sha256(char(runFile))));

% Duplicate top-level logging names must be rejected, never selected silently.
dataset = dataset.addElement(dataset.getElement('plant_state'));
[~,availability] = ecu.simulation.extract_logs(dataset,contract,0.1);
assert(~availability.available(1));

% Existing MATLAB archives use the same named accessor.
legacy.config = config;
legacy.plant.state = zeros(7,101);
legacy.plant.time_s = plantTime;
legacy.log.u_applied = [1 2;3 4;5 6];
legacy.log.t = [0 0.05];
s = ecu.analysis.get_signal(legacy,"command.applied.Fy");
assert(isequal(s.values,[3 4]));

% Resolve real A6 data and explicit workspace bindings without simulating a model.
prepared = ecu.simulation.prepare_vehicle(Root=projectRoot, ...
    LoggingProfile="debug",StopTime=0.1);
input = ecu.simulation.make_input(prepared);
assert(isa(input,'Simulink.SimulationInput'));
assert(isequal(size(prepared.variables.plantInitialState),[7 1]));

% Exercise the manifest failure path without touching a user's Simulink models.
prepared.options.Model = "ecu_intentionally_missing_model";
prepared.results_root = string(fullfile(folder,'runs'));
failed = ecu.simulation.run(prepared);
assert(failed.status == "failed");
catalog = ecu.simulation.catalog(prepared.results_root);
assert(height(catalog) == 1);
assert(isfile(fullfile(failed.directory,'metadata','request.mat')));

sources = dir(fullfile(root,'src','**','*.m'));
for index = 1:numel(sources)
    messages = checkcode(fullfile(sources(index).folder,sources(index).name),'-id');
    for message = 1:numel(messages)
        assert(~strcmp(messages(message).id,'SYNER'),'MATLAB syntax error.');
    end
end
fprintf('Pipeline checks passed. Artifacts: %s\n',folder);
end
