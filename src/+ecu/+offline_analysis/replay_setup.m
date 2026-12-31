function setup = replay_setup(solver, record, config, cap, start)
%REPLAY_SETUP Reset and install frozen stage data and available initialization.
% Solver must have been generated from this exact model/configuration.
% Missing recorded fields stay zero; setup reports initialization completeness.
ecu.offline_analysis.validate_record(record,config);
validateattributes(cap,{'numeric'},{'scalar','integer','positive','finite'});
start=string(start);
assert(ismember(start,["warm","cold"]),'Start must be warm or cold.');
solver.reset();
for stage=0:config.N
    solver.set('p',record.P(:,stage+1),stage);
    if stage<config.N
        solver.set('constr_lh',record.LowerBounds(:,stage+1),stage);
        solver.set('constr_uh',record.UpperBounds(:,stage+1),stage);
    end
end
solver.set('constr_x0',record.X0);
if start=="warm"
    guess=struct( ...
        'x', ...
        record.WarmX, ...
        'u', ...
        record.WarmU);
else
    guess=ecu.control.initial_guess(record.X0,record.P,config);
end
solver.set('init_x',guess.x);
solver.set('init_u',guess.u ./ config.input_scale);
% Optional complete recorded initialization, when actually available.
available=["x";"u"];
if start=="warm" && isfield(record,'InitialIterate') && ~isempty(record.InitialIterate)
    ecu.offline_analysis.restore_iterate(solver,record.InitialIterate);
    available=union(available,string(fieldnames(record.InitialIterate)),'stable');
end
% Reapply fixed problem data after restoring an iterate. Never let a stale x0
% guess replace the launch equality bounds. Stage references are optional
% recorded data; zero references are explicit defaults in this project's OCP.
solver.set('constr_x0',record.X0);
if isfield(record,'StageReferences') && ~isempty(record.StageReferences)
    for stage=0:config.N-1
        solver.set('cost_y_ref',record.StageReferences(:,stage+1),stage);
    end
else
    for stage=0:config.N-1, solver.set('cost_y_ref',zeros(8,1),stage); end
end
terminal=zeros(5,1);
if isfield(record,'TerminalReference') && ~isempty(record.TerminalReference)
    terminal=record.TerminalReference;
end
solver.set('cost_y_ref',terminal,config.N);
for stage=0:config.N-1
    lower=config.lbu; upper=config.ubu;
    if isfield(record,'InputLowerBounds') && ~isempty(record.InputLowerBounds)
        lower=record.InputLowerBounds(:,stage+1);
    end
    if isfield(record,'InputUpperBounds') && ~isempty(record.InputUpperBounds)
        upper=record.InputUpperBounds(:,stage+1);
    end
    solver.set('constr_lbu',lower ./ config.input_scale,stage);
    solver.set('constr_ubu',upper ./ config.input_scale,stage);
end
solver.set('nlp_solver_max_iter',cap);
setup=struct( ...
    'Start', ...
    start, ...
    'Cap', ...
    cap, ...
    'RestoredFields', ...
    available, ...
    'RecordedInitializationComplete', ...
    start=="warm" && all(ismember(["x","u","sl","su","lam","pi"],available)), ...
    'ColdAdaptation', ...
    "Six states: repeat tracking coordinates; advance station using frozen vr and launch speed error.", ...
    'MissingInitializationPolicy', ...
    "Reset missing fields to zero; never reuse post-solve telemetry as incoming guesses.");
end
