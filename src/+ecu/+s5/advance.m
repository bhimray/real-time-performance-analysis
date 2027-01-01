function [scene, reason] = advance(scene, config)
%ADVANCE Integrate 1 ms plant steps with the command held over one period.
lane.vehicle = config.vehicle;
lane.reference = ecu.scenario.path_signals(scene.Instance, [0 1000], config.vehicle);
lane.reference.station_m = [0 1000];
context = ecu.model.create_plant_context(lane, config);
reason = "running";
for i = 1:round(config.Ts/0.001)
    scene.State = ecu.model.plant_rk4(scene.State, scene.Applied, context, 0.001);
    time = scene.K*config.Ts + i*0.001;
    event = ecu.scenario.check_termination(scene.Instance, time, scene.State(7), scene.State(1));
    if event.stop
        reason = string(event.reason);
        break
    elseif scene.State(6) <= 0.5
        reason = "stop";
        break
    end
end
scene.K = scene.K + 1;
end
