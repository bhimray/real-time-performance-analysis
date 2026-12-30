function result = runPcBatch(options)
%RUNPCBATCH Replay frozen five-state/N40 Gate A records on the PC.
% Run=false loads/checks the saved harness without solving.
% Results and native logs are saved as MAT/CSV in a unique data-root session.
% This checks completion, cap/status and finite commands; not full usability
% or the independent 20-record replay-convention certificate.
arguments
    options.Run (1, 1) logical = true
end
%% Load and pack the frozen replay library
dataRoot = fullfile(ecu.io.dataRoot(), 'S4', 'F1');
sourceFile = fullfile(dataRoot, 'gate_a', 'target_library', 'gate_target_library.mat');
artifact = ecu.s4.support.readArtifact(sourceFile);
records = artifact.Payloads;
count = numel(records);
assert(count > 0, 'ecu:s4:ReplayEmpty', 'Replay library is empty.');
packed = zeros(3165, count);
recording = strings(count, 1);
sampleK = zeros(count, 1);
for i = 1:count
    replayRecord = records{i};
    assert(replayRecord.iteration_cap == 5 && numel(replayRecord.parameter_traj) == 779, ...
        'ecu:s4:ReplayShape', 'Require the verified five-state/N40 cap-5 payload.');
    assert(isempty(replayRecord.StageReferences) && isempty(replayRecord.TerminalReference) && ...
        isempty(replayRecord.InputLowerBounds) && isempty(replayRecord.InputUpperBounds), ...
        'ecu:s4:ReplayPorts', 'Additional reference/input-bound ports need explicit mapping.');
    packed(:, i) = [ ...
        replayRecord.lbx_0(:); ...
        replayRecord.ubx_0(:); ...
        replayRecord.parameter_traj(:); ...
        reshape(replayRecord.LowerBounds(:, 2:end), 195, 1); ...
        reshape(replayRecord.UpperBounds(:, 2:end), 195, 1); ...
        replayRecord.LowerBounds(:, 1); ...
        replayRecord.UpperBounds(:, 1); ...
        replayRecord.x_init(:); ...
        replayRecord.u_init(:); ...
        replayRecord.pi_init(:); ...
        replayRecord.slacks_init(:); ...
        zeros(1050, 1); ...
        replayRecord.iteration_cap];
    recording(i) = replayRecord.Recording;
    sampleK(i) = replayRecord.k;
end
assert(all(isfinite(packed), 'all'), 'ecu:s4:ReplayFinite', 'Nonfinite replay input.');
%% Resolve the PC solver interface
sFunctionName = 'acados_solver_sfunction_eo_gate_timing_target';
folder = fullfile(fileparts(ecu.project.root()), 'ECUControl', 'offline', 'eo_gate_timing_target');
addpath(fullfile(folder, 'c_generated_code'));
assert(exist(sFunctionName, 'file') == 3, 'ecu:s4:ReplayMex', 'Build the timing S-function MEX first.');
%% Load the existing replay harness and assign this library
model = 'gateA_batch_pc';
modelFile = fullfile(ecu.project.root(), 'models', 'components', model + ".slx");
assert(isfile(modelFile), 'ecu:s4:ReplayModel', ...
    'The saved Gate A batch model is missing: %s', modelFile);
if ~bdIsLoaded(model)
    load_system(modelFile);
end
assert(strcmpi(get_param(model, 'FileName'), modelFile), ...
    'ecu:s4:ReplayModel', 'The open batch model comes from another path.');
assert(strcmp(get_param(model, 'SimulationStatus'), 'stopped'), ...
    'ecu:s4:ReplayBusy', 'Stop the current replay before assigning new records.');
assert(strcmp(get_param([model '/TimingSolver'], 'FunctionName'), sFunctionName), ...
    'ecu:s4:ReplaySolver', 'The model must use the dedicated Gate A timing solver.');
modelWorkspace = get_param(model, 'ModelWorkspace');
assignin(modelWorkspace, 'gatePacked', packed);
set_param(model, 'StopTime', num2str(count * 6));
set_param(model, 'SimulationCommand', 'update');

%% Execute and save the PC replay
open_system(model);
result = struct('Model', model, 'RecordCount', count, 'Executed', false);
if ~options.Run
    return
end
session = string(datetime('now', 'Format', 'yyyyMMdd_HHmmss_SSS'));
output = fullfile(dataRoot, 'gate_a', 'pc_replay', "pc_batch_sim_" + session);
assert(~isfolder(output), 'ecu:s4:ReplaySession', 'Session already exists.');
ecu.s4.support.ensureReadmeMap(output);
try
    simulation = sim(model);
    logs = simulation.logsout;
    valid = logs.getElement('valid').Values;
    ids = logs.getElement('runId').Values;
    rows = find(valid.Data == 1);
    runIds = double(ids.Data(rows));
    getValues = @(name) double(logs.getElement(name).Values.Data(rows));
    iterations = getValues('iterations');
    status = getValues('status');
    results = table(runIds(:), valid.Time(rows), iterations(:), status(:), ...
        getValues('solverTime'), getValues('qpTime'), getValues('linearizationTime'), ...
        'VariableNames', {'RecordId', 'SimulationTime_s', 'Iterations', 'Status', ...
        'SolverTime_s', 'QpTime_s', 'LinearizationTime_s'});
    mapping = table((1:count)', recording, sampleK, 'VariableNames', {'RecordId', 'Recording', 'k'});
    passed = numel(rows) == count && isequal(runIds(:), (1:count)') && ...
        all(iterations == 5) && all(ismember(status, [0 2 3 7]));
    commands = logs.getElement('u0').Values;
    resultCommands = reshape(commands.Data, size(commands.Data, 1), []);
    results.U1 = resultCommands(rows, 1);
    results.U2 = resultCommands(rows, 2);
    results.U3 = resultCommands(rows, 3);
    passed = passed && all(isfinite(resultCommands(rows, :)), 'all');
    fault = logs.getElement('driverFault').Values;
    passed = passed && ~any(fault.Data);
    result = struct('Executed', true, 'Passed', passed, 'Results', results, 'RecordMap', mapping, ...
        'Logs', logs, 'Payloads', {records}, 'SourceFile', sourceFile, 'Model', model, ...
        'SolverBuild', load(fullfile(folder, 'offline_build.mat')), ...
        'Note', 'PC completion/count/status check; not full usability or convention certification.');
    ecu.s4.support.saveArtifact(output, 'gate_pc_results', result);
    fprintf('Saved: %s\n', output);
    disp(results);
    assert(passed, 'ecu:s4:ReplayFailed', 'Replay failed checks; evidence was saved.');
catch err
    failure = struct('Message', err.message, 'Identifier', err.identifier, 'SourceFile', sourceFile);
    ecu.s4.support.saveArtifact(output, 'gate_pc_failure', failure);
    rethrow(err)
end
end
