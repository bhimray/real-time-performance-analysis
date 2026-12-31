function ports = format_simulink_inputs( ...
    measuredState, parameterTrajectory, frictionCoefficient, warmStart, config)
%FORMAT_SIMULINK_INPUTS Pack signals for the configured acados S-function.
%
%   This MATLAB helper prepares data; it does not create a Simulink model.
%   See docs/SIMULINK_GUIDE.md for port dimensions and connection guidance.
%
%   Each trajectory column represents one prediction node. Flattening with
%   (:) therefore places all entries of stage zero before stage one.
%   Optional warmStart.pi is 6-by-N; .sl and .su are 5-by-N. .lam is the
%   packed stage-major vector. Omitted fields use zero initialization.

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
ports.lh_0 = lowerBounds(:, 1);
ports.uh_0 = upperBounds(:, 1);
ports.lh = reshape(lowerBounds(:, 2:end), 5 * (N - 1), 1);
ports.uh = reshape(upperBounds(:, 2:end), 5 * (N - 1), 1);

ports.x_init = warmStart.x(:);
solverInputGuess = warmStart.u ./ config.input_scale;
ports.u_init = solverInputGuess(:);

% No terminal multiplier/slack entries; stage-zero bounds include six states.
lamSize = 2 * (3 + nx + 5 + 5) + 26 * (N - 1);
ports.pi_init = zeros(nx * N, 1);
ports.slacks_init = zeros(10 * N, 1);
ports.lam_init = zeros(lamSize, 1);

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

