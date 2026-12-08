function launch = launchDescriptorTable(selection, scene)
%LAUNCHDESCRIPTORTABLE Reuse frozen launch states and existing obstacle geometry.
count = numel(selection.Records);
values = NaN(count,9);
layout = ecu.control.parameter_layout();
for row = 1:count
    record = selection.Records(row);
    p = record.P(:,1);
    constraints = ecu.control.constraint_expressions(record.X0,p);
    distances = sqrt(max(0,constraints(4:5)+1));
    values(row,:) = [record.X0(:).',p(layout.s),p(layout.vx),distances(:).'];
end
launch = [scene(:,{'family','instance','k'}),array2table(values,'VariableNames', ...
    {'launch_e_m','launch_psi_rad','launch_v_error_mps','launch_vy_mps','launch_yaw_rate_radps', ...
    'launch_station_m','vx_mps','obstacle1_distance','obstacle2_distance'})];
end
