function validate_config(config)
%VALIDATE_CONFIG Check controller dimensions and settings before a build.
%
%   The six-state, three-input, nineteen-parameter layout is fixed by A3-A5.
%   This function catches inconsistent settings before acados generates code.

%% Model and horizon dimensions

validateattributes(config.N, {'double'}, ...
    {'scalar', 'integer', '>=', 1});

validateattributes(config.Ts, {'double'}, ...
    {'scalar', 'positive', 'finite'});

assert(config.nx == 6 && config.nu == 3 && config.np == 19, ...
    'ecu:Dimensions', ...
    'This formulation requires nx=6, nu=3, np=19.');

%% Symmetric positive-definite cost matrices

validateattributes(config.W, {'double'}, ...
    {'size', [8, 8], 'finite', 'real'});

validateattributes(config.We, {'double'}, ...
    {'size', [5, 5], 'finite', 'real'});

assert(isequal(config.W, config.W.') && all(eig(config.W) > 0));
assert(isequal(config.We, config.We.') && all(eig(config.We) > 0));

%% Input bounds

validateattributes(config.lbu, {'double'}, ...
    {'size', [3, 1], 'finite', 'real'});

validateattributes(config.ubu, {'double'}, ...
    {'size', [3, 1], 'finite', 'real'});

assert(all(config.lbu < config.ubu));

%% Solver settings and slack penalties

validateattributes(config.max_iter, {'double'}, ...
    {'scalar', 'integer', 'positive'});

validateattributes(config.cond_N, {'double'}, ...
    {'scalar', 'integer', '>=', 1, '<=', config.N});

validateattributes(config.qp_max_iter, {'double'}, ...
    {'scalar', 'integer', 'positive'});

validateattributes(config.tolerance, {'double'}, ...
    {'scalar', 'positive', 'finite'});

validateattributes(config.slack_linear, {'double'}, ...
    {'size', [5, 1], 'positive', 'finite'});

validateattributes(config.slack_quadratic, {'double'}, ...
    {'size', [5, 1], 'positive', 'finite'});

validateattributes(config.input_scale, {'double'}, ...
    {'size', [3, 1], 'positive', 'finite'});
assert(isequal(config.input_scale, [9000; 9000; 6000]), 'ecu:InputScale', ...
    'The normalized formulation requires the prescribed fixed input scales.');

validateattributes(config.export_iterate_history, {'logical'}, {'scalar'});
assert(config.sfunction_schema_version == 2, 'ecu:SfunctionSchema', ...
    'Require the run-control S-function interface, schema 2.');

%% Physical constants

parameterNames = fieldnames(config.vehicle);

for parameter = 1:numel(parameterNames)
    value = config.vehicle.(parameterNames{parameter});

    validateattributes(value, {'double'}, ...
        {'scalar', 'positive', 'finite'});
end

end
