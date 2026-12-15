function [scene, provenance] = sceneDescriptorTable(selection, readable, signals, options)
%SCENEDESCRIPTORTABLE Extract recorded scene values and separate their provenance.
arguments
    selection (1,1) struct
    readable (1,1) struct
    signals (1,1) struct
    options.SceneMetadata (1,1) struct = struct()
end
signals = ecu.s3b.offline_tools.resolveDescriptorSignals(readable,signals);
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
provenance = struct( ...
    'SpeedSources', ...
    strings(count,2), ...
    'TrafficSlots', ...
    nan(count,2), ...
    'PredictionOffset_s', ...
    nan(count,1), ...
    'AccelerationSource', ...
    strings(count,1), ...
    'Reason', ...
    strings(count,1));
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
    traffic = ecu.s3b.offline_tools.measuredTrafficSpeeds(readable,record,selection.Config);
    absent = ~isfinite(speeds);
    speeds(absent) = traffic.Values(absent);
    provenance.SpeedSources(row,:) = "explicit recorded channel";
    provenance.SpeedSources(row,absent) = traffic.Source;
    provenance.TrafficSlots(row,:) = traffic.Slots;
    provenance.PredictionOffset_s(row) = traffic.Offset_s;
    provenance.Reason(row) = traffic.Reason;
    acceleration = leadAcceleration.Values(row);
    provenance.AccelerationSource(row) = "explicit recorded channel";
    if ~isfinite(acceleration)
        acceleration = ecu.s3b.offline_tools.commandedLeadAcceleration( ...
            options.SceneMetadata,relativeTime,speeds(1));
        provenance.AccelerationSource(row) = "unavailable";
        if isfield(options.SceneMetadata,'Available') && options.SceneMetadata.Available
            provenance.AccelerationSource(row) = options.SceneMetadata.Source + ...
                "; phase from recorded speed under the verified constant-braking profile";
        end
    end
    if ~isfinite(acceleration)
        provenance.Reason(row) = provenance.Reason(row) + ...
            " Verified commanded acceleration/phase is unavailable; no measured derivative is substituted.";
    end
    values(row,:) = [mu,p(layout.dpsi_pr),abs(p(layout.dpsi_pr)),p(layout.emax), ...
        p(layout.vr),relativeTime,p(layout.obstacle1(1)),speeds(1), ...
        acceleration,p(layout.obstacle2(1)),speeds(2)];
end
scene = [table(family,instance,k),array2table(values,'VariableNames', ...
    {'mu','curvature_per_m','abs_curvature_per_m','road_upper_m','reference_speed_mps', ...
    't_k_s','lead_station_m','lead_speed_mps','lead_acceleration_mps2','target_station_m','target_speed_mps'})];
end
