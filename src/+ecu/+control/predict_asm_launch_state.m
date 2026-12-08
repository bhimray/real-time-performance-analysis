function [xLaunch, sLaunch] = predict_asm_launch_state( ...
    xMeasured, vxMeasured, sMeasured, uApplied, roadFamilyId, roadFamilyData, config)
%PREDICT_ASM_LAUNCH_STATE Advance one controller tick for the A6 launch.
% The current ASM horizon uses constant road curvature and reference speed.
% Hold the measured longitudinal speed and the applied command over this step.
%#codegen

assert(roadFamilyId == 1 || roadFamilyId == 2, ...
    'Expected ASM road family 1 or 2.');

x = reshape(xMeasured, 5, 1);
u = reshape(uApplied, 3, 1);
Ts = config.Ts;

road = roadFamilyData(:, double(roadFamilyId));
curvature = road(1);
referenceSpeed = road(2);
vehicle = config.vehicle;
referenceSideslip = curvature * (-vehicle.lr + ...
    vehicle.m * vehicle.lf * referenceSpeed^2 / ...
    (2 * vehicle.Cy * (vehicle.lf + vehicle.lr)));

index = ecu.control.parameter_layout();
p = zeros(19, 1);
p(index.vx) = vxMeasured;
p(index.s) = sMeasured;
p(index.psi_pvr) = referenceSideslip;
p(index.dpsi_pr) = curvature;
p(index.vr) = referenceSpeed;

k1 = ecu.model.vehicle_rhs(x, u, p, config);
x2 = x + (Ts / 2) * k1;
k2 = ecu.model.vehicle_rhs(x2, u, p, config);
x3 = x + (Ts / 2) * k2;
k3 = ecu.model.vehicle_rhs(x3, u, p, config);
x4 = x + Ts * k3;
k4 = ecu.model.vehicle_rhs(x4, u, p, config);
xLaunch = x + (Ts / 6) * (k1 + 2*k2 + 2*k3 + k4);

% Integrate ds/dt = speed error + reference speed at the same RK4 stages.
sLaunch = sMeasured + Ts * (referenceSpeed + ...
    (x(3) + 2*x2(3) + 2*x3(3) + x4(3)) / 6);
end
