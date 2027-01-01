function tests = test_ocp_guideline_alignment
%TEST_OCP_GUIDELINE_ALIGNMENT Verify the new formulation without compiling/solving.
tests = functiontests(localfunctions);
end

function testRequestedConfigurationOnly(testCase)
c = controller_config();
ecu.control.validate_config(c);
verifyEqual(testCase, [c.nx c.nu c.np c.N c.cond_N], [6 3 19 40 15]);
verifyEqual(testCase, c.Ts, 0.05);
verifyEqual(testCase, c.slack_linear, [1e3; 1e3; 1e4; 1e4; 1e4]);
verifyEqual(testCase, c.slack_quadratic, c.slack_linear);
verifyEqual(testCase, [c.max_iter c.qp_max_iter c.tolerance], [200 100 1e-6]);
verifyEqual(testCase, c.lbu ./ c.input_scale, [-1; -1; -1]);
verifyEqual(testCase, c.ubu ./ c.input_scale, [0.5; 1; 1]);
end

function testDynamicsPhysicalAndNormalizedMaps(testCase)
import casadi.*
c = controller_config();
i = ecu.control.controller_initialization(c);
x = [0.3; 0.04; -1; 0.2; 0.03; 120];
u = [1000; 1500; 200];
p = i.P(:, 1);
p(3:5) = [0.02; 1/400; 1e-4];
m = ecu.model.vehicle_model(c);
f = Function('s6_dynamics', {m.x, m.u, m.p}, {m.f_expl_expr});
expected = ecu.model.vehicle_rhs(x, u, p, c);
verifyEqual(testCase, full(f(x, u ./ c.input_scale, p)), expected, AbsTol=1e-12);
verifyEqual(testCase, expected(6), x(3) + p(8));
end

function testPhysicalCostAndNoStationPenalty(testCase)
import casadi.*
c = controller_config();
i = ecu.control.controller_initialization(c);
m = ecu.model.vehicle_model(c);
x = [0.3; 0.04; -1; 0.2; 0.03; 120];
u = [1000; 1500; 200];
p = i.P(:, 1);
y = [x(1:5); u - ecu.control.feedforward(p, c)];
cost = 0.5 * m.cost_y_expr.' * c.W * m.cost_y_expr;
f = Function('s6_cost', {m.x, m.u, m.p}, {cost});
verifyEqual(testCase, full(f(x, u ./ c.input_scale, p)), 0.5 * y.' * c.W * y, AbsTol=1e-10);
x(6) = x(6) + 100;
verifyEqual(testCase, full(f(x, u ./ c.input_scale, p)), 0.5 * y.' * c.W * y, AbsTol=1e-10);
h = Function('s6_input_hessian', {m.x, m.u, m.p}, {hessian(cost, m.u)});
verifyEqual(testCase, diag(full(h(x, u ./ c.input_scale, p))), [81; 81; 3.6], AbsTol=1e-12);
verifyEqual(testCase, m.cost_y_expr_e.numel(), 5);
end

function testObstacleUsesOptimizedStation(testCase)
c = controller_config();
i = ecu.control.controller_initialization(c);
p = i.P(:, 1);
p(2) = -1000; % The path-lookup station must not control obstacle separation.
x = zeros(6, 1);
x(6) = p(10);
h = ecu.control.constraint_expressions(x, p);
verifyEqual(testCase, h(4), -1, AbsTol=1e-12);
x(6) = p(10) + p(13);
h = ecu.control.constraint_expressions(x, p);
verifyEqual(testCase, h(4), 0, AbsTol=1e-12);
end

function testColdStationAndSolverPortUnits(testCase)
c = controller_config();
i = ecu.control.controller_initialization(c);
x = zeros(6, 1);
x(6) = 42;
w = ecu.control.initial_guess(x, i.P, c);
verifyEqual(testCase, w.x(6, :), 42 + (0:c.N) * 25 * c.Ts, AbsTol=1e-12);
w.u = repmat([900; -1800; 600], 1, c.N);
w.pi = zeros(c.nx, c.N);
runControl = struct('reset_solver', 0, 'iteration_cap', 200, ...
    'solve_enable', 1, 'run_id', 1, 'job_tick', 1);
ports = ecu.control.format_simulink_inputs(x, i.P, i.mu, w, c, runControl);
verifyEqual(testCase, reshape(ports.u_init, 3, []), repmat([0.1; -0.2; 0.1], 1, c.N), AbsTol=1e-12);
verifyEqual(testCase, numel(ports.x_init), 6 * 41);
verifyEqual(testCase, numel(ports.pi_init), 6 * 40);
verifyEqual(testCase, numel(ports.lam_init), 38 + 26 * 39);
verifyEqual(testCase, numel(ports.slacks_init), 10 * 40);
end

function testOcpDimensionsAndRowPenalties(testCase)
c = controller_config();
i = ecu.control.controller_initialization(c);
ocp = ecu.control.ocp_nmpc_setup(c, i.x0, i.P(:, 1), i.mu, fullfile(tempdir, 's6_ocp_test'));
ocp.make_consistent(); % MATLAB consistency only; no build or solver execution.
verifyEqual(testCase, [ocp.dims.nx ocp.dims.nu ocp.dims.ny ocp.dims.ny_e], [6 3 8 5]);
verifyEqual(testCase, ocp.cost.zl, c.slack_linear);
verifyEqual(testCase, ocp.cost.Zu_0, c.slack_quadratic);
verifyEqual(testCase, ocp.constraints.lbu, [-1; -1; -1]);
verifyEqual(testCase, ocp.constraints.ubu, [0.5; 1; 1]);
verifyEqual(testCase, ocp.solver_options.qp_solver_cond_N, 15);
verifyEqual(testCase, ocp.solver_options.cost_scaling, ones(41, 1));
end

function testPhysicalPlantRetainsSevenStateOrder(testCase)
c = controller_config();
i = ecu.control.controller_initialization(c);
context = struct('config', c, 'parameter_template', i.P(:, 1), ...
    'index', ecu.control.parameter_layout(), 'station_min_m', -100, 'station_max_m', 100);
x = [0.1; 0.02; -2; 0.2; 0.03; 22; 50];
u = [1000; 1500; 200];
d = ecu.model.plant_rhs(x, u, context);
verifySize(testCase, d, [7 1]);
verifyEqual(testCase, d(6), u(1) / c.vehicle.m + x(4) * x(5), AbsTol=1e-12);
verifyEqual(testCase, d(7), x(3) + 25, AbsTol=1e-12);
end

function testNormalizedInputMultipliersNotScaledTwice(testCase)
c = controller_config();
i = ecu.control.controller_initialization(c);
w = ecu.control.initial_guess(i.x0, i.P, c);
[lower, upper] = ecu.control.constraint_bounds(i.P(:, 1), i.mu, c);
record = struct('P', i.P, 'LowerBounds', repmat(lower, 1, c.N), ...
    'UpperBounds', repmat(upper, 1, c.N));
lam = repmat({zeros(26, 1)}, c.N + 1, 1);
lam{1} = zeros(38, 1);
lam{1}(1:3) = [7; 8; 9];
result = struct('X', w.x, 'U', repmat([900; 0; 0], 1, c.N), ...
    'LowerSlack', zeros(5, c.N), 'UpperSlack', zeros(5, c.N), ...
    'Cost', 0, 'FinalIterate', struct('lam', {lam}));
metadata = ecu.offline_analysis.reference_metadata(result, record, c);
verifyEqual(testCase, metadata.Rows.Margin(1:3), [1.1; 1; 1], AbsTol=1e-12);
verifyEqual(testCase, metadata.Rows.Multiplier(1:3), [7; 8; 9]);
end

function testRecordedNormalizedControlsVerifyInPhysicalUnits(testCase)
c = controller_config();
i = ecu.control.controller_initialization(c);
w = ecu.control.initial_guess(i.x0, i.P, c);
u = repmat([0.1; -0.2; 0.3], 1, c.N);
record = struct('Time_s', 0, 'RecordedX', w.x, ...
    'RecordedU', c.input_scale .* u, 'RecordedLowerSlack', zeros(5, c.N), ...
    'RecordedUpperSlack', zeros(5, c.N));
h = struct('Available', true, 'OutputSource', "direct_sfunction", ...
    'ReturnedX0Available', true, 'U0Available', true, 'Time_s', 0, ...
    'ResultValid', 1, 'ResultJobTick', 1, 'X', w.x, 'U', u, ...
    'LowerSlack', zeros(5, c.N), 'UpperSlack', zeros(5, c.N));
ecu.s3b.offline_tools.verifyReturnedActivity(record, c, struct('horizon', h), 1);
record.RecordedU = u; % Accidental failure to unscale must not be accepted.
verifyError(testCase, @() ecu.s3b.offline_tools.verifyReturnedActivity( ...
    record, c, struct('horizon', h), 1), 'ecu:s3b:ReturnedActivity');
end

function testLegacyFiveStateInputRejected(testCase)
c = controller_config();
legacy = c;
legacy.nx = 5;
verifyError(testCase, @() ecu.control.validate_config(legacy), 'ecu:Dimensions');
i = ecu.control.controller_initialization(c);
verifyError(testCase, @() ecu.control.constraint_expressions(zeros(5, 1), i.P(:, 1)), 'ecu:StateLayout');
verifyError(testCase, @() ecu.model.vehicle_rhs(zeros(5, 1), zeros(3, 1), i.P(:, 1), c), 'ecu:StateInputLayout');
end
