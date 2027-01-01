function ports = format_simulink_inputs( ...
    measuredState, parameterTrajectory, frictionCoefficient, warmStart, config, runControl)
%FORMAT_SIMULINK_INPUTS Pack signals for the configured acados S-function.
%
%   This MATLAB helper prepares data; it does not create a Simulink model.
%   Use ecu.control.sfunction_port_contract(config) for port order and units.
%
%   runControl explicitly supplies reset_solver, iteration_cap, solve_enable,
%   run_id and job_tick. No run identity or solve-enable value is inferred.
%
%   Each trajectory column represents one prediction node. Flattening with
%   (:) therefore places all entries of stage zero before stage one.
%   Optional warmStart.pi is 6-by-N; .sl and .su are 5-by-N. .lam is the
%   packed stage-major vector. Omitted fields use zero initialization.

if nargin < 6
    error('ecu:RunControlRequired', ...
        'Supply reset_solver, iteration_cap, solve_enable, run_id and job_tick explicitly.');
end

assert(config.nx == 6 && isfield(config, 'input_scale'), ...
    'ecu:SolverFormulation', 'Expected the six-state normalized-input configuration.');

% Dimensions are compile-time constants for the baseline Simulink interface.
if coder.target('MATLAB')
    N = config.N;
    np = config.np;
    nx = config.nx;
else
    N = 40;
    np = 19;
    nx = 6;
    assert(config.N == N && config.np == np && config.nx == nx, ...
        'Generated S-function input layout requires nx=6, N=40 and np=19.');
end
%% Validate measurements and initial guesses

validateattributes(measuredState, {'double'}, ...
    {'size', [nx, 1], 'finite', 'real'});

validateattributes(parameterTrajectory, {'double'}, ...
    {'size', [np, N + 1], 'finite', 'real'});

validateattributes(warmStart.x, {'double'}, ...
    {'size', [nx, N + 1], 'finite', 'real'});

validateattributes(warmStart.u, {'double'}, ...
    {'size', [3, N], 'finite', 'real'});

assert(all(parameterTrajectory(1, :) == parameterTrajectory(1, 1)), ...
    'ecu:FrozenVx', ...
    'vx must be frozen.');

%% Validate explicit run identity and execution controls
required = {'reset_solver', 'iteration_cap', 'solve_enable', 'run_id', 'job_tick'};
assert(isstruct(runControl) && isscalar(runControl) && all(isfield(runControl, required)), ...
    'ecu:RunControlRequired', 'Run control must contain all five named scalar fields.');
controls = [double(runControl.reset_solver), double(runControl.iteration_cap), ...
    double(runControl.solve_enable), double(runControl.run_id), double(runControl.job_tick)];
validateattributes(controls, {'double'}, {'size', [1, 5], 'finite', 'real'});
assert(ismember(controls(1), [0 1]) && ismember(controls(3), [0 1]) && ...
    controls(2) >= 1 && controls(2) <= config.max_iter && controls(2) == fix(controls(2)) && ...
    controls(4) >= 1 && controls(4) == fix(controls(4)) && ...
    controls(5) >= 0 && controls(5) == fix(controls(5)), ...
    'ecu:RunControlValues', 'Require binary flags, a valid cap, positive run ID and nonnegative integer job tick.');

%% Calculate bounds for the initial and intermediate stages

lowerBounds = zeros(5, N);
upperBounds = zeros(5, N);

for node = 1:(N + 1)
    [nodeLowerBounds, nodeUpperBounds] = ecu.control.constraint_bounds( ...
        parameterTrajectory(:, node), frictionCoefficient, config);

    if node <= N
        lowerBounds(:, node) = nodeLowerBounds;
        upperBounds(:, node) = nodeUpperBounds;
    end
end

%% Pack the named S-function inputs

ports.lbx_0 = measuredState;
ports.ubx_0 = measuredState;
ports.parameter_traj = parameterTrajectory(:);

% Stage zero has separate ports; the path ports contain stages 1 through N-1.
ports.lh = reshape(lowerBounds(:, 2:end), 5 * (N - 1), 1);
ports.uh = reshape(upperBounds(:, 2:end), 5 * (N - 1), 1);
ports.lh_0 = lowerBounds(:, 1);
ports.uh_0 = upperBounds(:, 1);
ports.reset_solver = controls(1);

ports.x_init = warmStart.x(:);
solverInputGuess = warmStart.u ./ config.input_scale;
ports.u_init = solverInputGuess(:);

% No terminal multiplier/slack entries; stage-zero bounds include six states.
lamSize = 2 * (3 + nx + 5 + 5) + 26 * (N - 1);
ports.pi_init = zeros(nx * N, 1);
ports.slacks_init = zeros(10 * N, 1);
ports.lam_init = zeros(lamSize, 1);
ports.iteration_cap = controls(2);
ports.solve_enable = controls(3);
ports.run_id = controls(4);
ports.job_tick = controls(5);

if isfield(warmStart, 'pi')
    validateattributes(warmStart.pi, {'double'}, {'size', [nx, N], 'finite', 'real'});
    ports.pi_init = warmStart.pi(:);
end
if isfield(warmStart, 'lam')
    validateattributes(warmStart.lam, {'double'}, {'size', [lamSize, 1], 'finite', 'real'});
    ports.lam_init = warmStart.lam;
end
assert(isfield(warmStart, 'sl') == isfield(warmStart, 'su'), ...
    'Provide both lower and upper warm-start slacks.');
if isfield(warmStart, 'sl') && isfield(warmStart, 'su')
    validateattributes(warmStart.sl, {'double'}, {'size', [5, N], 'finite', 'real'});
    validateattributes(warmStart.su, {'double'}, {'size', [5, N], 'finite', 'real'});
    % Each column is [sl_stage; su_stage], as expected by slacks_init.
    ports.slacks_init = reshape([warmStart.sl; warmStart.su], 10 * N, 1);
end

end

