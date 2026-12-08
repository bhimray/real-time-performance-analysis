function scene = sceneDescriptorTable(selection, readable, signals)
%SCENEDESCRIPTORTABLE Extract scene-only quantities from recorded launch data.
records = selection.Records;
time = [records.Time_s].';
count = numel(records);
familySignal = ecu.s3b.offline_tools.descriptorSignal(readable,signals.Family,time);
leadSpeed = ecu.s3b.offline_tools.descriptorSignal(readable,signals.LeadSpeed,time);
leadAcceleration = ecu.s3b.offline_tools.descriptorSignal(readable,signals.LeadAcceleration,time);
targetSpeed = ecu.s3b.offline_tools.descriptorSignal(readable,signals.TargetSpeed,time);
family = strings(count,1);
valid = isfinite(familySignal.Values);
family(valid) = "F" + string(familySignal.Values(valid));
instance = repmat(string(selection.Recording),count,1);
k = [records.Index].';
values = NaN(count,11);
layout = ecu.control.parameter_layout();
for row = 1:count
    record = records(row);
    p = record.P(:,1);
    % Recover friction from the two recorded envelope bounds using the existing
    % constraint constructor. Agreement is required; no default friction is guessed.
    mu = NaN;
    try
        [~,unitBounds] = ecu.control.constraint_bounds(p,1,selection.Config);
        candidates = record.UpperBounds(1:2,1)./unitBounds(1:2);
        if all(isfinite(candidates)) && all(candidates > 0) && ...
                abs(diff(candidates)) <= 1e-10*max(1,max(abs(candidates)))
            mu = mean(candidates);
        end
    catch
        % Invalid/missing bounds leave only this descriptor unavailable.
    end
    windows = selection.Preparation.Boundaries;
    window = find(time(row) >= windows.RunningStart_s & time(row) <= windows.StoppingEnd_s);
    relativeTime = NaN;
    if isscalar(window)
        relativeTime = time(row)-windows.RunningStart_s(window);
    end
    speeds = [leadSpeed.Values(row),targetSpeed.Values(row)];
    % Traffic speed is usable only when a unique active slot matches the
    % recorded obstacle's station AND lateral offset exactly. No nearest slot
    % or ordering convention is guessed.
    if isfield(readable,'traffic') && readable.traffic.Available
        traffic = readable.traffic;
        trafficRow = find(traffic.Time_s <= time(row),1,'last');
        if ~isempty(trafficRow)
            obstacleRows = {layout.obstacle1,layout.obstacle2};
            for obstacle = 1:2
                geometry = p(obstacleRows{obstacle});
                slots = find(traffic.Active(trafficRow,:) & ...
                    traffic.Station_m(trafficRow,:) == geometry(1) & ...
                    traffic.Offset_m(trafficRow,:) == geometry(2));
                if isnan(speeds(obstacle)) && isscalar(slots)
                    speeds(obstacle) = traffic.Speed_mps(trafficRow,slots);
                end
            end
        end
    end
    values(row,:) = [mu,p(layout.dpsi_pr),abs(p(layout.dpsi_pr)),p(layout.emax), ...
        p(layout.vr),relativeTime,p(layout.obstacle1(1)),speeds(1), ...
        leadAcceleration.Values(row),p(layout.obstacle2(1)),speeds(2)];
end
scene = [table(family,instance,k),array2table(values,'VariableNames', ...
    {'mu','curvature_per_m','abs_curvature_per_m','road_upper_m','reference_speed_mps', ...
    't_k_s','lead_station_m','lead_speed_mps','lead_acceleration_mps2','target_station_m','target_speed_mps'})];
end
