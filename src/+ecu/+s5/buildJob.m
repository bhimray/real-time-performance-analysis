function job = buildJob(scene, memory, config)
%BUILDJOB Create a frozen six-state problem from a seven-state plant sample.
% Plant order is [e psi v vy yawRate vx station]. Commands use physical units.
x = scene.State;
instance = scene.Instance;
t = scene.K * config.Ts;
job = ecu.offline_analysis.empty_record();
job.Index = scene.K;
job.Time_s = t;
current = ecu.scenario.prepare_horizon(instance, t, x(7), x(6), [], config);
rhs = @(state) ecu.model.vehicle_rhs(state, scene.Applied, current(:,1), config);
state = x([1:5,7]);
h = config.Ts;
a = rhs(state);
b = rhs(state + h*a/2);
c = rhs(state + h*b/2);
d = rhs(state + h*c);
job.X0 = state + h*(a + 2*b + 2*c + d)/6;

% Stage zero is at k+1. Shift the existing forecast by one stage without
% revealing a future change in obstacle acceleration.
job.P = ecu.scenario.prepare_horizon(instance, t, job.X0(6), x(6), [], config);
traffic = ecu.scenario.obstacle_states(instance, t);
for j = 1:2
    dt = (1:config.N+1)*h;
    if traffic.acceleration(j) < 0
        dt = min(dt, -traffic.speed(j)/traffic.acceleration(j));
    end
    job.P(10+4*(j-1),:) = traffic.s(j) + traffic.speed(j)*dt + ...
        traffic.acceleration(j)*dt.^2/2;
end
mu = instance.friction_coefficient;
[lo, hi] = ecu.control.constraint_bounds(job.P(:,1), mu, config);
job.LowerBounds = repmat(lo, 1, config.N);
job.UpperBounds = repmat(hi, 1, config.N);
lo = config.lbu;
hi = config.ubu;
if instance.family_id == 3
    limit = mu * config.vehicle.m * config.vehicle.g / sqrt(2);
    lo(1:2) = max(lo(1:2), -limit);
    hi(1:2) = min(hi(1:2), limit);
end
job.InputLowerBounds = repmat(lo, 1, config.N);
job.InputUpperBounds = repmat(hi, 1, config.N);
job.StageReferences = zeros(8, config.N);
job.TerminalReference = zeros(5, 1);
if isempty(memory)
    guess = ecu.control.initial_guess(job.X0, job.P, config);
    job.WarmX = guess.x;
    job.WarmU = guess.u;
else
    z = ecu.s5.shiftPlan(memory.Plan, scene.K - memory.Base, job.X0);
    job.InitialIterate = z;
    job.WarmX = [z.x{:}];
    job.WarmU = config.input_scale .* [z.u{:}];
end
ecu.offline_analysis.validate_record(job, config);
end
