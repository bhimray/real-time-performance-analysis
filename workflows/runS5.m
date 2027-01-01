function result = runS5(stage, options)
%RUNS5 Run one explicit stage of the offline paired intervention experiment.
% With no arguments inspect the training manifest without running a solver.
if nargin == 0
    stage = "audit";
end
if nargin < 2
    options = s5_config();
end
assert(all(ismember(options.Families,1:4)) && all(ismember(options.Instances,1:20)), ...
    'S5 requires training IDs 1 to 20 and families 1 to 4.');
assert(isrow(options.Families) && isrow(options.Instances) && ...
    numel(unique(options.Families)) == numel(options.Families) && ...
    numel(unique(options.Instances)) == numel(options.Instances));
result = [];
switch string(stage)
    case "audit"
        result = ecu.s5.auditRecordings(options);
    case "acquire"
        % Generate dedicated desktop A6 baselines only on explicit request.
        handles = ecu.s5.solvers(options);
        ecu.s5.acquire(options,handles);
    case "select"
        result = ecu.s5.prepare(options);
    case "protocol"
        % Validate selection before loading either native solver.
        ecu.s5.readSelection(options);
        handles = ecu.s5.solvers(options);
        result = ecu.s5.runBatch(options,handles);
    case "process"
        result = ecu.s5.process(options);
    case "plot"
        ecu.s5.plotAll(options);
    otherwise
        error('Unknown S5 stage %s.',stage);
end
end
